"""Select delivery fields; preserve source rows for PostgreSQL quality checks."""
import argparse
import csv
from pathlib import Path

FIELDS = {
    'Order Id': 'order_id',
    'Order Item Id': 'order_item_id',
    'Days for shipping (real)': 'actual_days',
    'Days for shipment (scheduled)': 'scheduled_days',
    'Delivery Status': 'delivery_status',
    'Order Status': 'order_status',
    'Shipping Mode': 'shipping_mode',
    'Order Region': 'order_region',
}
NUMERIC = {'order_id', 'order_item_id', 'actual_days', 'scheduled_days'}

def prepare(source, destination, encoding):
    if source.resolve() == destination.resolve():
        raise ValueError('Input and output must be different files.')
    with source.open(encoding=encoding, newline='') as src:
        reader = csv.DictReader(src)
        missing = set(FIELDS) - set(reader.fieldnames or [])
        if missing:
            raise ValueError(f'Missing source columns: {sorted(missing)}')
        # Validate before writing so invalid input does not leave a partial CSV.
        rows = []
        for line, row in enumerate(reader, 2):
            cleaned = {}
            for original, target in FIELDS.items():
                value = (row.get(original) or '').strip()
                if target in NUMERIC and value:
                    try:
                        value = str(int(value))
                    except ValueError:
                        raise ValueError(f'Invalid integer in {original}, CSV line {line}') from None
                cleaned[target] = value
            rows.append(cleaned)
    with destination.open('w', encoding='utf-8', newline='') as dst:
        writer = csv.DictWriter(dst, fieldnames=FIELDS.values())
        writer.writeheader()
        writer.writerows(rows)
    print(f'Wrote {len(rows):,} order-item rows to {destination}. No rows deduplicated.')

if __name__ == '__main__':
    p = argparse.ArgumentParser()
    p.add_argument('source', type=Path)
    p.add_argument('--output', type=Path, default=Path('delivery_items.csv'))
    p.add_argument('--encoding', default='latin-1')
    a = p.parse_args()
    prepare(a.source, a.output, a.encoding)

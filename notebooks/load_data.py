import pandas as pd
from sqlalchemy import create_engine
import os

engine = create_engine('postgresql://postgres:postgres @localhost:5432/olist')

data_path = 'data/'

archivos = {
    'customers': 'olist_customers_dataset.csv',
    'geolocation': 'olist_geolocation_dataset.csv',
    'order_items': 'olist_order_items_dataset.csv',
    'order_payments': 'olist_order_payments_dataset.csv',
    'order_reviews': 'olist_order_reviews_dataset.csv',
    'orders': 'olist_orders_dataset.csv',
    'products': 'olist_products_dataset.csv',
    'sellers': 'olist_sellers_dataset.csv',
    'product_category_translation': 'product_category_name_translation.csv'
}

for tabla, archivo in archivos.items():
    ruta = os.path.join(data_path, archivo)
    df = pd.read_csv(ruta)
    df.to_sql(tabla, engine, if_exists='replace', index=False)
    print(f'{tabla} cargada - {len(df)} filas')
    
print('\nBase de datos lista.')
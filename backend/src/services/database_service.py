import os
from supabase import create_client
from common.config import SUPABASE_SERVICE_KEY, SUPABASE_URL


class DataBaseService:

    def __init__(self):
        self.supabase =  create_client(
            supabase_url=SUPABASE_URL,
            supabase_key=SUPABASE_SERVICE_KEY
        )
    

    def insert_data(self, data):
        response = self.supabase.table("clothing_items").insert(
            data.model_dump(mode="json")
        ).execute()

        print(response)
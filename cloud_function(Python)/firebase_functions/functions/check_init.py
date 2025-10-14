import firebase_admin
from firebase_admin import firestore
import os
import sys

print("--- check_init.py: Script start ---")
print(f"Current working directory: {os.getcwd()}")
print(f"Python path: {sys.path}")

try:
    print("--- check_init.py: Attempting Firebase Admin SDK initialization ---")
    # Initialize Firebase Admin SDK
    # In a local environment, this will attempt to use Application Default Credentials
    firebase_admin.initialize_app()
    print("--- check_init.py: Firebase Admin SDK initialized successfully! ---")

    # Optionally, try to get a Firestore client to test further
    db = firestore.client()
    print("--- check_init.py: Firestore client obtained successfully! ---")

except Exception as e:
    print(f"--- check_init.py: ERROR during initialization: {e}")
    import traceback
    traceback.print_exc() # Print full traceback for detailed error
    
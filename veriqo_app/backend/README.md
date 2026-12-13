# Veriqo Backend — Flask, MySQL, ML & Testing Guide (Windows CMD)

## 1. Prerequisites
- **Python 3.10+** (verified on Python `3.10.10`)
- **XAMPP** (for MySQL + phpMyAdmin)
- **Postman** (optional, for manual API inspection)

---

## 2. Create Virtual Environment & Install Dependencies
From `c:\Users\HP\My_Projects\veriqo_app`:
```cmd
cd backend
python -m venv .venv
.venv\Scripts\activate.bat
pip install -r requirements.txt
```

---

## 3. Configure XAMPP MySQL (`veriqo_db`)
1. Open **XAMPP Control Panel** and click **Start** on **Apache** and **MySQL**.
2. Open `http://localhost/phpmyadmin` in your browser.
3. Click **New** -> Database name: `veriqo_db` -> Collation: `utf8mb4_unicode_ci` -> **Create**.
4. Copy `.env.example` to `.env`:
```cmd
copy .env.example .env
```
5. Verify `DATABASE_URL` in `backend\.env`:
```ini
DATABASE_URL=mysql+mysqlconnector://root:@127.0.0.1:3306/veriqo_db
```
*(Replace `root:` if your XAMPP MySQL root user has a password, and set strong random `SECRET_KEY` and `JWT_SECRET_KEY` values.)*

---

## 4. Initialize Migrations & Seed the 35-Product Catalogue
From `c:\Users\HP\My_Projects\veriqo_app\backend` (with `.venv` activated):
```cmd
set FLASK_APP=run.py
flask db init
flask db migrate -m "Initial Veriqo multi-category schema"
flask db upgrade
python -m app.scripts.seed_database
```
This safely seeds:
- 5 categories (`smartphones`, `headphones`, `smartwatches`, `laptops`, `skincare`)
- Category-specific aspects & product-subtype toggles (e.g., `white_cast` enabled on sunscreens)
- 20 electronics products + 15 verified skincare products (total **35 products**)

---

## 5. Train & Evaluate the ML Sentiment Model
```cmd
python -m app.scripts.prepare_dataset --synthetic-demo
python -m app.scripts.train_model --version-tag veriqo_tfidf_logreg_v1 --record-db
python -m app.scripts.evaluate_model
```
To import an **authorized real customer review dataset** (CSV or Excel):
```cmd
python -m app.scripts.import_reviews --file path\to\reviews.csv --source-name "Dataset Name" --dataset-label "Verified Customer Reviews" --license "CC-BY-4.0"
```

---

## 6. Run Backend Tests
```cmd
pytest -v tests
```

---

## 7. Run Flask Server for Your Physical Android Phone
1. Find your laptop's Wi-Fi LAN IPv4 address:
```cmd
ipconfig
```
Look for **Wireless LAN adapter Wi-Fi -> IPv4 Address** (for example `192.168.1.15`).
2. Allow TCP port `5000` through Windows Firewall (run Command Prompt as Administrator if needed):
```cmd
netsh advfirewall firewall add rule name="Veriqo Flask 5000" dir=in action=allow protocol=TCP localport=5000
```
3. Start Flask on `0.0.0.0:5000`:
```cmd
python run.py
```
4. Test from your laptop browser: `http://127.0.0.1:5000/api/v1/health`
5. Build or run Flutter pointing to your laptop's LAN IP (or set it inside the Sign In -> **Server URL** dialog):
```cmd
cd ..
flutter build apk --debug --dart-define=VERIQO_API_BASE_URL=http://192.168.1.15:5000
```
Install `build\app\outputs\flutter-apk\app-debug.apk` on your phone (connected to the same Wi-Fi).

---

## 8. Postman Import
1. Open Postman -> **Import** -> select `backend/postman/Veriqo_API_v1.postman_collection.json`.
2. Run **01. Health Check**, **02. Auth - Register**, and **03. Auth - Login** (automatically saves `jwtToken` for all protected requests).

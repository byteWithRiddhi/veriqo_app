VERIQO PRODUCT IMAGE PLACEMENT GUIDE
====================================

You can add real product images without modifying any Dart code.
Supported formats: .png, .webp, .jpg, .jpeg

1. Folder Structure:
   assets/images/products/smartphones/
   assets/images/products/audio/
   assets/images/products/watches/
   assets/images/products/laptops/
   assets/images/products/skincare/

2. Recommended Filenames (by Product ID or filename):
   Option A (Recommended - Product ID):
     assets/images/products/smartphones/sp_01.png
     assets/images/products/audio/hp_01.png
     assets/images/products/watches/sw_01.png
     assets/images/products/laptops/lp_01.png
     assets/images/products/skincare/sk_01.png

   Option B (Filename matching demo_catalogue.json):
     Smartphones (assets/images/products/smartphones/ or assets/images/products/):
     - iphone_15.png, galaxy_s24.png, pixel_8.png, oneplus_12.png, xiaomi_14.png

     Audio (assets/images/products/audio/ or assets/images/products/):
     - sony_wh1000xm5.png, bose_qc_ultra.png, jbl_tune_760nc.png, sennheiser_momentum_4.png, boat_rockerz_551anc.png

     Watches (assets/images/products/watches/ or assets/images/products/):
     - noise_colorfit_pro_5.png, boat_wave_sigma.png, fastrack_revoltt_fs1.png, galaxy_watch6.png, amazfit_gtr_4.png

     Laptops (assets/images/products/laptops/ or assets/images/products/):
     - dell_inspiron_15.png, hp_pavilion_15.png, asus_vivobook_16.png, lenovo_ideapad_slim_5.png, acer_aspire_5.png

     Skincare (assets/images/products/skincare/):
     - sk_01.png .. sk_15.png (or slug filenames configured in the database)

3. Automatic Fallback:
   If a product image file is absent, Veriqo automatically displays the category
   placeholder image in assets/images/placeholders/<category>.png (or a local
   vector icon fallback).

4. After adding new image files:
   Run: flutter pub get
   Then rebuild your APK: flutter build apk --debug

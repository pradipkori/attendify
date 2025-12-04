Attendify – Smart Attendance System 📱🎓

Attendify is a Flutter + Firebase based mobile application that brings automation to attendance systems using QR Code + Face Recognition.

🚀 Features
👨‍🎓 Student Module

Student login with Firebase Auth

Scan lecture QR codes

Capture selfie for attendance verification

Face similarity check using ML Kit

View attendance history

👨‍💼 Admin Module

Admin login panel

Create new lectures with expiry

Register students

Store student face embeddings

Manage records from Firestore

🧠 Face Recognition (ML Kit)

Extracts facial landmarks

Generates normalized face embeddings

Uses cosine similarity for matching

Prevents duplicate or invalid attendance

📸 Selfie Verification Flow

Student scans lecture QR

App opens selfie capture screen

Embedding extracted & compared with Firestore

If match ≥ 0.80 → Attendance saved

Success screen displayed

🛠 Tech Stack

Flutter 3+

Firebase Auth

Cloud Firestore

Google ML Kit (Face Detection)

Provider State Management

MobileScanner (QR Scanning)

📦 Installation
flutter pub get
flutter run

Contributing

Contributions are welcome! You can:

Open Issues

Suggest features

Submit Pull Requests

📬 Contact

Developer: Pradip Kori
📧 pradipkorii2005@gmail.com
 
🔗 LinkedIn: https://www.linkedin.com/in/pradip-kori-0a884937b/
 

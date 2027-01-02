import 'package:flutter/foundation.dart';
final language = ValueNotifier<int>(0);
String get reportLanguage => const ['English','Hindi','Hinglish','Bengali'][language.value];
String tr(String key) => language.value==0 ? key : translations[key]![language.value-1];
const translations = {
  "Estimates only, not medical advice.": [
    "केवल अनुमान, चिकित्सकीय सलाह नहीं।",
    "Sirf estimates hain, medical advice nahi.",
    "শুধু অনুমান, চিকিৎসার পরামর্শ নয়।"
  ],
  "Choose a provider": [
    "प्रदाता चुनें",
    "Provider chunein",
    "প্রদানকারী বাছুন"
  ],
  "Test connection & find models": [
    "कनेक्शन जाँचें और मॉडल खोजें",
    "Connection check karein aur models dhoondhein",
    "সংযোগ পরীক্ষা করে মডেল খুঁজুন"
  ],
  "Save on this device": [
    "इस डिवाइस पर सहेजें",
    "Device par save karein",
    "এই ডিভাইসে রাখুন"
  ],
  "Disconnect": [
    "कनेक्शन हटाएँ",
    "Disconnect karein",
    "সংযোগ বিচ্ছিন্ন করুন"
  ],
  "API key if required": [
    "ज़रूरत हो तो API कुंजी",
    "Zaroori ho toh API key",
    "প্রয়োজনে API কী"
  ],
  "Use a restricted key. The selected host receives your key and can retain requests or charge for usage.": [
    "सीमित अधिकार वाली कुंजी दें। चुने गए होस्ट को कुंजी मिलेगी। वह अनुरोध रख सकता है या शुल्क ले सकता है।",
    "Limited access wali key use karein. Host ko key milegi aur woh requests rakh sakta hai ya fees le sakta hai.",
    "সীমিত অনুমতির কী দিন। নির্বাচিত হোস্ট কী পাবে এবং অনুরোধ রাখতে বা খরচ নিতে পারে।"
  ],
  "Save and use": [
    "सहेजें और उपयोग करें",
    "Save aur use karein",
    "রেখে ব্যবহার করুন"
  ],
  "Use for session": [
    "सिर्फ़ इस बार",
    "Sirf abhi ke liye",
    "শুধু এইবার"
  ],
  "Unlock FoodLens": [
    "FoodLens खोलें",
    "FoodLens kholein",
    "FoodLens খুলুন"
  ],
  "Choose an image": [
    "तस्वीर चुनें",
    "Photo chunein",
    "ছবি বাছুন"
  ],
  "Today": [
    "आज",
    "Aaj",
    "আজ"
  ],
  "7 days": [
    "7 दिन",
    "7 din",
    "৭ দিন"
  ],
  "30 days": [
    "30 दिन",
    "30 din",
    "৩০ দিন"
  ],
  "Set": [
    "तय करें",
    "Set karein",
    "ঠিক করুন"
  ],
  "Share by macro weight": [
    "वज़न के अनुसार पोषक तत्वों का अनुपात",
    "Weight ke hisaab se macro share",
    "ওজন অনুযায়ী পুষ্টির অনুপাত"
  ],
  "Health Connect • steps today": [
    "Health Connect • आज के कदम",
    "Health Connect • aaj ke steps",
    "Health Connect • আজকের পদক্ষেপ"
  ],
  "Language • main controls": [
    "भाषा",
    "Bhasha",
    "ভাষা"
  ],
  "Appearance": [
    "रूप",
    "Theme",
    "থিম"
  ],
  "Light": [
    "हल्का",
    "Light",
    "হালকা"
  ],
  "Dark": [
    "गहरा",
    "Dark",
    "গাঢ়"
  ],
  "Goal": [
    "लक्ष्य",
    "Lakshya",
    "লক্ষ্য"
  ],
  "Maintain": [
    "स्थिर रखें",
    "Maintain karein",
    "একই রাখুন"
  ],
  "Gain": [
    "बढ़ाएँ",
    "Badhayein",
    "বাড়ান"
  ],
  "Lose": [
    "घटाएँ",
    "Ghatayein",
    "কমান"
  ],
  "Add personal notes": [
    "निजी नोट जोड़ें",
    "Notes jodein",
    "নিজের নোট লিখুন"
  ],
  "Diet notes • kept on device": [
    "खानपान के नोट • डिवाइस पर",
    "Diet notes • device par",
    "খাবারের নোট • ডিভাইসে"
  ],
  "Off • set again after reboot": [
    "बंद • रीस्टार्ट के बाद फिर लगाएँ",
    "Off • restart ke baad phir set karein",
    "বন্ধ • রিস্টার্টের পরে আবার দিন"
  ],
  "Save photo thumbnails with meals": [
    "भोजन के साथ छोटी तस्वीर रखें",
    "Meal ke saath chhoti photo rakhein",
    "খাবারের সঙ্গে ছোট ছবি রাখুন"
  ],
  "Show totals on home widget": [
    "विजेट पर कुल दिखाएँ",
    "Widget par total dikhayein",
    "উইজেটে মোট দেখান"
  ],
  "Require device unlock": [
    "डिवाइस अनलॉक ज़रूरी",
    "Device unlock zaroori",
    "ডিভাইস আনলক আবশ্যক"
  ],
  "Widget totals are hidden when lock is on. Turning photos off affects future meals only.": [
    "लॉक होने पर विजेट में कुल नहीं दिखता। फ़ोटो बंद करने से सिर्फ़ नए भोजन प्रभावित होंगे।",
    "Lock par widget totals hidden hain. Photos off karna sirf naye meals par laagu hoga.",
    "লক করলে মোট লুকোনো থাকে। ছবি বন্ধ করলে শুধু নতুন খাবারে প্রভাব পড়বে।"
  ],
  "Restore backup": [
    "बैकअप लौटाएँ",
    "Backup restore karein",
    "ব্যাকআপ ফেরান"
  ],
  "Encrypted backup": [
    "एन्क्रिप्टेड बैकअप",
    "Encrypted backup",
    "এনক্রিপ্ট করা ব্যাকআপ"
  ],
  "Download offline classifier": [
    "ऑफ़लाइन मॉडल डाउनलोड करें",
    "Offline model download karein",
    "অফলাইন মডেল নামান"
  ],
  "Use bundled model": [
    "मूल मॉडल उपयोग करें",
    "Default model use karein",
    "মূল মডেল ব্যবহার করুন"
  ],
  "Food sources & recipes": [
    "स्रोत और व्यंजन",
    "Sources aur recipes",
    "উৎস ও রেসিপি"
  ],
  "Set current model rates": [
    "मॉडल का शुल्क तय करें",
    "Model rates set karein",
    "মডেলের খরচ ঠিক করুন"
  ],
  "Add food": [
    "भोजन जोड़ें",
    "Khana jodein",
    "খাবার যোগ করুন"
  ],
  "Edit food": [
    "भोजन बदलें",
    "Khana edit karein",
    "খাবার সম্পাদনা করুন"
  ],
  "Food name": [
    "भोजन का नाम",
    "Khane ka naam",
    "খাবারের নাম"
  ],
  "Portion (g)": [
    "मात्रा (ग्राम)",
    "Quantity (g)",
    "পরিমাণ (গ্রাম)"
  ],
  "Use 1–70 characters": [
    "1–70 अक्षर लिखें",
    "1–70 characters likhein",
    "১–৭০ অক্ষর লিখুন"
  ],
  "Report wrong or offensive AI result": [
    "गलत या आपत्तिजनक AI जवाब की शिकायत करें",
    "Galat ya offensive AI result report karein",
    "ভুল বা আপত্তিকর AI ফলাফল জানান"
  ],
  "Saved on this device.": [
    "डिवाइस पर सहेजा गया।",
    "Device par save hua.",
    "ডিভাইসে রাখা হয়েছে।"
  ],
  "Generate report?": [
    "रिपोर्ट बनाएँ?",
    "Report banayein?",
    "রিপোর্ট বানাবেন?"
  ],
  "Send": [
    "भेजें",
    "Bhejein",
    "পাঠান"
  ],
  "Delete meal": [
    "भोजन मिटाएँ",
    "Meal delete karein",
    "খাবার মুছুন"
  ],
  "Replace food": [
    "भोजन बदलें",
    "Khana badlein",
    "খাবার বদলান"
  ],
  "Remove": [
    "हटाएँ",
    "Hatayein",
    "সরান"
  ],
  "Grams": [
    "ग्राम",
    "Gram",
    "গ্রাম"
  ]
};

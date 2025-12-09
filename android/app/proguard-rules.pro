# Razorpay SDK keep rules
-keep class com.razorpay.** { *; }
-dontwarn com.razorpay.**
-keep class proguard.annotation.** { *; }
-dontwarn proguard.annotation.**

# Flutter specific
-keep class io.flutter.** { *; }
-dontwarn io.flutter.embedding.**

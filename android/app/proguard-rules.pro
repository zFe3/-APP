# R8 keep rules for the app.

# Keep ONNX Runtime and OpenCV JNI bridge classes used by paddle_ocr_native.
-keep class ai.onnxruntime.** { *; }
-keep class org.opencv.** { *; }
-keep class com.flespark.paddle_ocr_native.** { *; }

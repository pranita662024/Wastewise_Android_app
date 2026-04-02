import 'dart:convert';
import 'package:http/http.dart' as http;

class RoboflowService {
  final String apiKey = "w9zj4D37bKUGyKaJX18V";

  final String modelUrl =
      "https://classify.roboflow.com/smit_project-lhz5f/3";

  Future<String> classifyImage(String imagePath) async {
    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse("$modelUrl?api_key=$apiKey"),
      );

      // Attach image file
      request.files.add(
        await http.MultipartFile.fromPath(
          'file',
          imagePath,
        ),
      );

      var response = await request.send();
      var responseData = await response.stream.bytesToString();

      print("STATUS CODE: ${response.statusCode}");
      print("RESPONSE: $responseData");

      if (response.statusCode == 200) {
        final data = jsonDecode(responseData);

        // ✅ Case 1: predictions object exists
        if (data != null && data["predictions"] != null) {
          Map<String, dynamic> preds = data["predictions"];

          if (preds.isEmpty) {
            return "unknown";
          }

          String bestClass = "";
          double maxConfidence = 0.0;

          // 🔥 Find highest confidence class
          preds.forEach((key, value) {
            double conf = 0.0;

            if (value is num) {
              conf = value.toDouble();
            } else if (value is Map && value["confidence"] != null) {
              conf = value["confidence"].toDouble();
            }

            if (conf > maxConfidence) {
              maxConfidence = conf;
              bestClass = key;
            }
          });

          print("✅ BEST CLASS: $bestClass ($maxConfidence)");

          return bestClass; // ✅ RETURN ONLY CLASS
        }

        // ✅ Case 2: direct top prediction
        else if (data["top"] != null) {
          return data["top"];
        }

        return "unknown";
      } else {
        return "error";
      }
    } catch (e) {
      print("ERROR: $e");
      return "error";
    }
  }
}
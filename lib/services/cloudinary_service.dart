import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class CloudinaryService {
  // Replace with your actual cloud name (from Cloudinary dashboard)
  static const String _cloudName = "djj71q0hn";
  // Replace with your unsigned upload preset name (created in Cloudinary settings)
  static const String _uploadPreset = "my_flutter_app";

  static Future<String?> uploadImage(XFile imageFile) async {
    try {
      final uri = Uri.parse('https://api.cloudinary.com/v1_1/$_cloudName/image/upload');
      final request = http.MultipartRequest('POST', uri);

      // Add the upload preset (required for unsigned uploads)
      request.fields['upload_preset'] = _uploadPreset;

      // Attach the image file
      request.files.add(await http.MultipartFile.fromPath('file', imageFile.path));

      // Send the request
      final streamedResponse = await request.send();
      final responseBody = await streamedResponse.stream.bytesToString();
      final responseData = jsonDecode(responseBody);

      if (streamedResponse.statusCode == 200 && responseData['secure_url'] != null) {
        return responseData['secure_url'];
      } else {
        print('Cloudinary upload failed: $responseData');
        return null;
      }
    } catch (e) {
      print('Cloudinary upload error: $e');
      return null;
    }
  }
}
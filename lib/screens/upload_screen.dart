import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class UploadScreen extends StatefulWidget {
  const UploadScreen({super.key});

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  final _titleController = TextEditingController();
  final _excerptController = TextEditingController();
  final _locationController = TextEditingController();
  File? _image;
  bool _isLoading = false;

  // 📸 Pilih gambar dari galeri atau kamera
  Future<void> _pickImage(ImageSource source) async {
  try {
    final picker = ImagePicker();

    // 🔸 Panggil image picker
    final picked = await picker.pickImage(
      source: source,
      imageQuality: 70,
      maxWidth: 1024,
    );

    if (picked == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak ada gambar yang dipilih')),
      );
      return;
    }

    // 🔸 Simpan ke variabel state
    setState(() {
      _image = File(picked.path);
    });
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Gagal membuka galeri: $e')),
    );
  }
}


  // 💾 Upload artikel (simpan gambar base64 ke Firestore)
  Future<void> _uploadArticle() async {
    if (_image == null ||
        _titleController.text.isEmpty ||
        _excerptController.text.isEmpty ||
        _locationController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lengkapi semua data dan pilih gambar!')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // 🔄 Ubah gambar ke Base64
      final bytes = await _image!.readAsBytes();
      final base64Image = base64Encode(bytes);

      // 💾 Simpan ke Firestore
      await FirebaseFirestore.instance.collection('articles').add({
        'title': _titleController.text,
        'excerpt': _excerptController.text,
        'location': _locationController.text,
        'rating': 4.5,
        'likes': false,
        'comments': [],
        'imageBase64': base64Image, // gambar disimpan dalam teks Base64
        'createdAt': FieldValue.serverTimestamp(),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Artikel berhasil disimpan!')),
      );

      // 🔁 Reset form
      setState(() {
        _isLoading = false;
        _titleController.clear();
        _excerptController.clear();
        _locationController.clear();
        _image = null;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal upload: $e')),
      );
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Upload Artikel'),
        backgroundColor: Colors.orange,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 🖼️ Preview gambar
            GestureDetector(
              onTap: () async {
                showModalBottomSheet(
                  context: context,
                  builder: (context) => _buildImagePickerSheet(),
                );
              },
              child: Container(
                height: 180,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(12),
                  image: _image != null
                      ? DecorationImage(image: FileImage(_image!), fit: BoxFit.cover)
                      : null,
                ),
                child: _image == null
                    ? const Center(
                        child: Icon(Icons.add_a_photo, size: 40, color: Colors.grey),
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 16),

            // 📝 Input data artikel
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Judul Artikel',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),

            TextField(
              controller: _excerptController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Deskripsi Singkat',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),

            TextField(
              controller: _locationController,
              decoration: const InputDecoration(
                labelText: 'Lokasi',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),

            // 🚀 Tombol upload
            _isLoading
                ? const Center(child: CircularProgressIndicator())
                : ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
                    ),
                    onPressed: _uploadArticle,
                    icon: const Icon(Icons.cloud_upload),
                    label: const Text('Upload Artikel', style: TextStyle(fontSize: 16)),
                  ),
          ],
        ),
      ),
    );
  }

  // 📱 Pilihan ambil gambar dari galeri / kamera
  Widget _buildImagePickerSheet() {
    return SafeArea(
      child: Wrap(
        children: [
          ListTile(
            leading: const Icon(Icons.photo_library),
            title: const Text('Pilih dari Galeri'),
            onTap: () {
              Navigator.pop(context);
              _pickImage(ImageSource.gallery);
            },
          ),
          ListTile(
            leading: const Icon(Icons.camera_alt),
            title: const Text('Ambil dari Kamera'),
            onTap: () {
              Navigator.pop(context);
              _pickImage(ImageSource.camera);
            },
          ),
        ],
      ),
    );
  }
}

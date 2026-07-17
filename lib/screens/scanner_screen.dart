import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/ocr_service.dart';
import 'ocr_result_screen.dart';

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  final ImagePicker _imagePicker = ImagePicker();
  final OCRService _ocrService = OCRService();

  XFile? _selectedImage;

  bool _isSelectingImage = false;
  bool _isReadingImage = false;

  bool get _isBusy => _isSelectingImage || _isReadingImage;

  Future<void> _selectImage(ImageSource source) async {
    if (_isBusy) {
      return;
    }

    setState(() {
      _isSelectingImage = true;
    });

    try {
      final XFile? image = await _imagePicker.pickImage(
        source: source,
        imageQuality: 95,
        preferredCameraDevice: CameraDevice.rear,
      );

      if (!mounted || image == null) {
        return;
      }

      setState(() {
        _selectedImage = image;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      _showMessage('Could not load the image: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isSelectingImage = false;
        });
      }
    }
  }

  Future<void> _readRouteSheet() async {
    final XFile? image = _selectedImage;

    if (image == null || _isBusy) {
      return;
    }

    setState(() {
      _isReadingImage = true;
    });

    try {
      final String recognizedText = await _ocrService.recognizeText(image.path);

      if (!mounted) {
        return;
      }

      if (recognizedText.isEmpty) {
        _showMessage('No text was detected. Try using a clearer photo.');
        return;
      }

      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (BuildContext context) {
            return OCRResultScreen(recognizedText: recognizedText);
          },
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      _showMessage('Could not read the route sheet: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isReadingImage = false;
        });
      }
    }
  }

  void _removeImage() {
    if (_isBusy) {
      return;
    }

    setState(() {
      _selectedImage = null;
    });
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
    unawaited(_ocrService.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan Route Sheet')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: <Widget>[
              Expanded(child: _buildImagePreview(context)),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _isBusy
                    ? null
                    : () => _selectImage(ImageSource.camera),
                icon: _isSelectingImage
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.camera_alt_outlined),
                label: Text(
                  _isSelectingImage ? 'Opening Camera...' : 'Take Photo',
                ),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(double.infinity, 56),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _isBusy
                    ? null
                    : () => _selectImage(ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Choose From Gallery'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 56),
                ),
              ),
              if (_selectedImage != null) ...<Widget>[
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _isBusy ? null : _readRouteSheet,
                  icon: _isReadingImage
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.document_scanner_outlined),
                  label: Text(
                    _isReadingImage
                        ? 'Reading Route Sheet...'
                        : 'Read Route Sheet',
                  ),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(double.infinity, 56),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: _isBusy ? null : _removeImage,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Remove Photo'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImagePreview(BuildContext context) {
    final XFile? image = _selectedImage;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(20),
      ),
      child: image == null
          ? const _EmptyScannerView()
          : ClipRRect(
              borderRadius: BorderRadius.circular(19),
              child: Image.file(
                File(image.path),
                fit: BoxFit.contain,
                errorBuilder:
                    (
                      BuildContext context,
                      Object error,
                      StackTrace? stackTrace,
                    ) {
                      return const Center(
                        child: Text('Could not display the selected image.'),
                      );
                    },
              ),
            ),
    );
  }
}

class _EmptyScannerView extends StatelessWidget {
  const _EmptyScannerView();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.document_scanner_outlined, size: 72),
            SizedBox(height: 16),
            Text(
              'Add a route-sheet photo',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            SizedBox(height: 8),
            Text(
              'Keep the whole page visible and avoid shadows or glare.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

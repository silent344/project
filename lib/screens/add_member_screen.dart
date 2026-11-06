import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import '../models/family_member.dart';
import '../models/reminder_settings.dart';
import '../models/special_date.dart';
import '../utils/date_utils.dart';
import '../widgets/add_special_date_dialog.dart';
import '../widgets/family_scope.dart';
import '../widgets/reminder_settings_dialog.dart';
import '../widgets/animations/fade_slide_animation.dart';

class AddMemberScreen extends StatefulWidget {
  const AddMemberScreen({super.key});

  @override
  State<AddMemberScreen> createState() => _AddMemberScreenState();
}

class _AddMemberScreenState extends State<AddMemberScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _customRelationController = TextEditingController();

  String _selectedRelation = 'Son';
  bool _isCustomRelation = false;
  bool _isSaving = false;
  File? _profileImage;

  final List<SpecialDate> _specialDates = [];
  ReminderSettings _reminderSettings = const ReminderSettings();

  final List<String> _predefinedRelations = [
    'Son',
    'Daughter',
    'Father',
    'Mother',
    'Brother',
    'Sister',
    'Spouse',
    'Grandfather',
    'Grandmother',
    'Uncle',
    'Aunt',
    'Cousin',
    'Friend',
    'Other',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _customRelationController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
    );

    if (pickedFile != null) {
      final croppedFile = await ImageCropper().cropImage(
        sourcePath: pickedFile.path,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Crop Profile Picture',
            toolbarColor: const Color(0xFF0A0E27),
            toolbarWidgetColor: const Color(0xFF00D4FF),
            initAspectRatio: CropAspectRatioPreset.square,
            lockAspectRatio: false,
          ),
          IOSUiSettings(title: 'Crop Profile Picture'),
        ],
      );

      if (croppedFile != null) {
        setState(() {
          _profileImage = File(croppedFile.path);
        });
      }
    }
  }

  void _openAddSpecialDateSheet([SpecialDate? existing]) {
    AddSpecialDateSheet.show(
      context,
      initialSpecialDate: existing,
      onSave: (specialDate) {
        setState(() {
          if (existing != null) {
            final index = _specialDates.indexWhere((d) => d.id == existing.id);
            if (index != -1) {
              _specialDates[index] = specialDate;
            }
          } else {
            _specialDates.add(specialDate);
          }
        });
      },
    );
  }

  Future<void> _saveMember() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }


    final finalRelation = _isCustomRelation
        ? _customRelationController.text.trim()
        : _selectedRelation;

    if (finalRelation.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please specify a relation'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final controller = FamilyScope.read(context);
    final newId = DateTime.now().microsecondsSinceEpoch.toString();

    String? profileImageUrl;
    if (_profileImage != null) {
      profileImageUrl = await controller.uploadProfilePicture(
        newId,
        _profileImage!,
      );
    }

    final newMember = FamilyMember(
      id: newId,
      name: _nameController.text.trim(),
      relation: finalRelation,
      profileImagePath: profileImageUrl,
      specialDates: _specialDates,
    );

    final success = await controller.addMember(newMember);

    if (!mounted) return;

    setState(() {
      _isSaving = false;
    });

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${newMember.name} added successfully!'),
          backgroundColor: const Color(0xFF10B981),
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to save member. Please try again.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  InputDecoration _buildInputDecoration({
    required String hintText,
    required IconData prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(color: Colors.white54, fontSize: 14),
      prefixIcon: Icon(prefixIcon, color: const Color(0xFF00D4FF), size: 20),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: const Color(0xFF131B3A).withValues(alpha: 0.7),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: const Color(0xFF00D4FF).withValues(alpha: 0.3),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF00D4FF), width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E27),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0E27),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: Colors.white,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Add Family Member',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
            shadows: [Shadow(color: Color(0xFF00D4FF), blurRadius: 4)],
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            children:
                [
                  // Avatar Placeholder
                  Center(
                    child: Column(
                      children: [
                        GestureDetector(
                          onTap: _pickImage,
                          child: Container(
                            width: 90,
                            height: 90,
                            decoration: BoxDecoration(
                              color: const Color(
                                0xFF00D4FF,
                              ).withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: const Color(
                                  0xFF00D4FF,
                                ).withValues(alpha: 0.3),
                                width: 1.5,
                              ),
                              image: _profileImage != null
                                  ? DecorationImage(
                                      image: FileImage(_profileImage!),
                                      fit: BoxFit.cover,
                                    )
                                  : null,
                            ),
                            child: _profileImage == null
                                ? const Center(
                                    child: Icon(
                                      Icons.add_a_photo_rounded,
                                      size: 32,
                                      color: Color(0xFF00D4FF),
                                    ),
                                  )
                                : null,
                          ),
                        ),
                        if (_profileImage != null) ...[
                          const SizedBox(height: 8),
                          TextButton.icon(
                            onPressed: () {
                              setState(() {
                                _profileImage = null;
                              });
                            },
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Colors.redAccent,
                              size: 16,
                            ),
                            label: const Text(
                              'Remove Photo',
                              style: TextStyle(
                                color: Colors.redAccent,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Full Name
                  TextFormField(
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                    style: const TextStyle(color: Colors.white),
                    decoration: _buildInputDecoration(
                      hintText: 'Full Name *',
                      prefixIcon: Icons.person_outline_rounded,
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter name';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),

                  // Relation Selection (Dropdown + Custom)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF131B3A).withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFF00D4FF).withValues(alpha: 0.3),
                      ),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _isCustomRelation ? 'Other' : _selectedRelation,
                        isExpanded: true,
                        dropdownColor: const Color(0xFF131B3A),
                        icon: const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: Color(0xFF00D4FF),
                        ),
                        items: _predefinedRelations.map((rel) {
                          return DropdownMenuItem<String>(
                            value: rel,
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.people_outline_rounded,
                                  size: 20,
                                  color: Color(0xFF00D4FF),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  rel,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                        onChanged: (newVal) {
                          if (newVal == null) return;
                          setState(() {
                            if (newVal == 'Other') {
                              _isCustomRelation = true;
                            } else {
                              _isCustomRelation = false;
                              _selectedRelation = newVal;
                            }
                          });
                        },
                      ),
                    ),
                  ),
                  if (_isCustomRelation) ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _customRelationController,
                      textCapitalization: TextCapitalization.words,
                      style: const TextStyle(color: Colors.white),
                      decoration: _buildInputDecoration(
                        hintText: 'Specify Relation * (e.g. Mentor, Cousin)',
                        prefixIcon: Icons.edit_outlined,
                      ),
                      validator: (value) {
                        if (_isCustomRelation &&
                            (value == null || value.trim().isEmpty)) {
                          return 'Please specify relation';
                        }
                        return null;
                      },
                    ),
                  ],
                  const SizedBox(height: 12),


                  // --- SPECIAL DATES SECTION ---
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF131B3A).withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xFF00D4FF).withValues(alpha: 0.3),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Row(
                              children: [
                                Text('🗓️', style: TextStyle(fontSize: 16)),
                                SizedBox(width: 8),
                                Text(
                                  'Add More Date',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                    shadows: [
                                      Shadow(
                                        color: Color(0xFF00D4FF),
                                        blurRadius: 4,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            TextButton.icon(
                              onPressed: () => _openAddSpecialDateSheet(),
                              icon: const Icon(Icons.add, size: 16),
                              label: const Text(
                                'Add',
                                style: TextStyle(fontSize: 13),
                              ),
                              style: TextButton.styleFrom(
                                foregroundColor: const Color(0xFF00D4FF),
                                visualDensity: VisualDensity.compact,
                              ),
                            ),
                          ],
                        ),
                        if (_specialDates.isEmpty) ...[
                          const SizedBox(height: 8),
                          const Text(
                            'No special dates added (e.g. Anniversaries, Marriage, Memorials).',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.white54,
                            ),
                          ),
                        ] else ...[
                          const SizedBox(height: 12),
                          ..._specialDates.map((special) {
                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.05),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: const Color(
                                    0xFF00D4FF,
                                  ).withValues(alpha: 0.2),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Text(
                                    special.type.icon,
                                    style: const TextStyle(fontSize: 16),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          special.title,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.white,
                                          ),
                                        ),
                                        Text(
                                          '${special.type.label} • ${AppDateFormatter.formatDate(special.date)}',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: Colors.white70,
                                          ),
                                        ),
                                        if (special.notes != null &&
                                            special.notes!.isNotEmpty)
                                          Text(
                                            special.notes!,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontStyle: FontStyle.italic,
                                              color: Colors.white54,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.edit_outlined,
                                      size: 16,
                                      color: Colors.white70,
                                    ),
                                    onPressed: () =>
                                        _openAddSpecialDateSheet(special),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      size: 16,
                                      color: Color(0xFFEF4444),
                                    ),
                                    onPressed: () {
                                      setState(() {
                                        _specialDates.removeWhere(
                                          (d) => d.id == special.id,
                                        );
                                      });
                                    },
                                  ),
                                ],
                              ),
                            );
                          }),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Save Member Button
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton(
                      onPressed: _isSaving ? null : _saveMember,
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF00D4FF),
                        foregroundColor: const Color(0xFF0A0E27),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        elevation: 0,
                      ),
                      child: _isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Color(0xFF0A0E27),
                              ),
                            )
                          : const Text(
                              'Save Member',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0A0E27),
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ].asMap().entries.map((entry) {
                  return FadeSlideAnimation(
                    delay: Duration(milliseconds: 30 * entry.key),
                    child: entry.value,
                  );
                }).toList(),
          ),
        ),
      ),
    );
  }
}

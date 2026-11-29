import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import '../models/family_member.dart';
import '../models/special_date.dart';
import '../utils/date_utils.dart';
import '../utils/image_helper.dart';
import '../widgets/add_special_date_dialog.dart';
import '../widgets/app_background.dart';
import '../widgets/family_scope.dart';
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
  String? _profileImageBase64;
  DateTime? _selectedBirthday;

  final List<SpecialDate> _specialDates = [];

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
      maxWidth: 600,
      maxHeight: 600,
      imageQuality: 70,
    );

    if (pickedFile != null) {
      if (!kIsWeb) {
        try {
          final croppedFile = await ImageCropper().cropImage(
            sourcePath: pickedFile.path,
            uiSettings: [
              AndroidUiSettings(
                toolbarTitle: 'Crop Profile Picture',
                toolbarColor: Colors.white,
                toolbarWidgetColor: const Color(0xFFFF6B6B),
                initAspectRatio: CropAspectRatioPreset.square,
                lockAspectRatio: false,
              ),
              IOSUiSettings(title: 'Crop Profile Picture'),
            ],
          );

          if (croppedFile != null) {
            final bytes = await croppedFile.readAsBytes();
            setState(() {
              _profileImageBase64 = 'data:image/jpeg;base64,${base64Encode(bytes)}';
            });
            return;
          }
        } catch (_) {}
      }

      final bytes = await pickedFile.readAsBytes();
      setState(() {
        _profileImageBase64 = 'data:image/jpeg;base64,${base64Encode(bytes)}';
      });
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

    // Ensure _selectedBirthday is saved into specialDates
    if (_selectedBirthday != null) {
      final existingIndex = _specialDates.indexWhere((d) => d.type == SpecialDateType.birthday);
      if (existingIndex != -1) {
        _specialDates[existingIndex] = _specialDates[existingIndex].copyWith(date: _selectedBirthday!);
      } else {
        _specialDates.insert(
          0,
          SpecialDate(
            id: 'dob_$newId',
            title: 'Birthday',
            type: SpecialDateType.birthday,
            date: _selectedBirthday!,
          ),
        );
      }
    }

    final newMember = FamilyMember(
      id: newId,
      name: _nameController.text.trim(),
      relation: finalRelation,
      profileImagePath: _profileImageBase64,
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
      hintStyle: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 14),
      prefixIcon: Icon(prefixIcon, color: const Color(0xFFFF6B6B), size: 20),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: const Color(0xFFFF6B6B).withValues(alpha: 0.15),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFFF6B6B), width: 1.5),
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
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
          systemOverlayStyle: SystemUiOverlayStyle.dark,
          leading: IconButton(
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 18,
              color: Color(0xFF1E2238),
            ),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: const Text(
            'Add Family Member',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1E2238),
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
                              color: const Color(0xFFFFF0ED),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: const Color(0xFFFF6B6B).withValues(alpha: 0.25),
                                width: 1.5,
                              ),
                              image: getProfileImageProvider(_profileImageBase64) != null
                                  ? DecorationImage(
                                      image: getProfileImageProvider(_profileImageBase64)!,
                                      fit: BoxFit.cover,
                                    )
                                  : null,
                            ),
                            child: getProfileImageProvider(_profileImageBase64) == null
                                ? const Center(
                                    child: Icon(
                                      Icons.add_a_photo_rounded,
                                      size: 32,
                                      color: Color(0xFFFF6B6B),
                                    ),
                                  )
                                : null,
                          ),
                        ),
                        if (_profileImageBase64 != null) ...[
                          const SizedBox(height: 8),
                          TextButton.icon(
                            onPressed: () {
                              setState(() {
                                _profileImageBase64 = null;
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
                    style: const TextStyle(color: Color(0xFF1E2238)),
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
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFFFF6B6B).withValues(alpha: 0.15),
                      ),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _isCustomRelation ? 'Other' : _selectedRelation,
                        isExpanded: true,
                        dropdownColor: Colors.white,
                        icon: const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: Color(0xFFFF6B6B),
                        ),
                        items: _predefinedRelations.map((rel) {
                          return DropdownMenuItem<String>(
                            value: rel,
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.people_outline_rounded,
                                  size: 20,
                                  color: Color(0xFFFF6B6B),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  rel,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: Color(0xFF1E2238),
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
                      style: const TextStyle(color: Color(0xFF1E2238)),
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

                  // Date of Birth (Birthday)
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _selectedBirthday ?? DateTime(2000, 1, 1),
                        firstDate: DateTime(1900),
                        lastDate: DateTime.now(),
                        builder: (context, child) {
                          return Theme(
                            data: Theme.of(context).copyWith(
                              colorScheme: const ColorScheme.light(
                                primary: Color(0xFFFF6B6B),
                                onPrimary: Colors.white,
                                surface: Colors.white,
                                onSurface: Color(0xFF1E2238),
                              ),
                            ),
                            child: child!,
                          );
                        },
                      );
                      if (picked != null) {
                        setState(() {
                          _selectedBirthday = picked;
                        });
                      }
                    },
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: const Color(0xFFFF6B6B).withValues(alpha: 0.15),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.cake_outlined, color: Color(0xFFFF6B6B), size: 20),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _selectedBirthday != null
                                  ? 'Birthday: ${AppDateFormatter.formatDate(_selectedBirthday!)}'
                                  : 'Select Date of Birth (Optional)',
                              style: TextStyle(
                                color: _selectedBirthday != null ? const Color(0xFF1E2238) : const Color(0xFF9CA3AF),
                                fontSize: 14,
                                fontWeight: _selectedBirthday != null ? FontWeight.w600 : FontWeight.normal,
                              ),
                            ),
                          ),
                          if (_selectedBirthday != null)
                            IconButton(
                              icon: const Icon(Icons.close_rounded, size: 18, color: Color(0xFF6B7280)),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              onPressed: () => setState(() => _selectedBirthday = null),
                            )
                          else
                            const Icon(Icons.calendar_today_rounded, size: 16, color: Color(0xFFFF6B6B)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // --- SPECIAL DATES SECTION ---
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xFFFF6B6B).withValues(alpha: 0.15),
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
                                    color: Color(0xFF1E2238),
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
                                foregroundColor: const Color(0xFFFF6B6B),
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
                              color: Color(0xFF6B7280),
                            ),
                          ),
                        ] else ...[
                          const SizedBox(height: 12),
                          ..._specialDates.map((special) {
                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8F9FD),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: const Color(0xFFFF6B6B).withValues(alpha: 0.15),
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
                                            color: Color(0xFF1E2238),
                                          ),
                                        ),
                                        Text(
                                          '${special.type.label} • ${AppDateFormatter.formatDate(special.date)}',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: Color(0xFF6B7280),
                                          ),
                                        ),
                                        if (special.notes != null &&
                                            special.notes!.isNotEmpty)
                                          Text(
                                            special.notes!,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontStyle: FontStyle.italic,
                                              color: Color(0xFF9CA3AF),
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
                                      color: Color(0xFF6B7280),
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
                        backgroundColor: const Color(0xFFFF6B6B),
                        foregroundColor: Colors.white,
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
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Save Member',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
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
    ),
  );
}
}

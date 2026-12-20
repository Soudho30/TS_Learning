import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/firebase_providers.dart';
import '../../auth/domain/app_user.dart';
import '../domain/course.dart';
import '../domain/course_failure.dart';

class CourseEditorScreen extends ConsumerStatefulWidget {
  const CourseEditorScreen({this.courseId, super.key});

  final String? courseId;

  @override
  ConsumerState<CourseEditorScreen> createState() => _CourseEditorScreenState();
}

class _CourseEditorScreenState extends ConsumerState<CourseEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _categoryController = TextEditingController();
  final _priceController = TextEditingController(text: '0');
  final _picker = ImagePicker();
  XFile? _thumbnail;
  String? _currentThumbnailUrl;
  String? _error;
  String? _draftCourseId;
  bool _isSaving = false;
  bool _initialized = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _categoryController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  void _initialize(Course course) {
    if (_initialized) return;
    _initialized = true;
    _titleController.text = course.title;
    _descriptionController.text = course.description;
    _categoryController.text = course.category;
    _priceController.text = course.price.toStringAsFixed(2);
    _currentThumbnailUrl = course.thumbnailUrl;
  }

  Future<void> _pickThumbnail() async {
    try {
      final image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (image != null && mounted) {
        setState(() {
          _thumbnail = image;
          _error = null;
        });
      }
    } on PlatformException {
      if (mounted) {
        setState(
          () => _error = 'The image could not be selected. Please try again.',
        );
      }
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
      _error = null;
    });

    try {
      final user = await ref.read(currentAppUserProvider.future);
      if (user == null || user.role != UserRole.teacher) {
        throw const CourseFailure(
          'A teacher profile is required to manage courses.',
        );
      }

      final repository = ref.read(courseRepositoryProvider);
      final price = double.parse(_priceController.text.trim());
      final courseId = widget.courseId ?? _draftCourseId;
      final id =
          courseId ??
          await repository.createCourse(
            teacherName: user.name,
            title: _titleController.text,
            description: _descriptionController.text,
            category: _categoryController.text,
            price: price,
          );
      _draftCourseId = id;

      if (courseId != null) {
        await repository.updateCourse(
          courseId: courseId,
          teacherName: user.name,
          title: _titleController.text,
          description: _descriptionController.text,
          category: _categoryController.text,
          price: price,
        );
      }

      if (_thumbnail case final image?) {
        await repository.uploadThumbnail(courseId: id, image: image);
      }

      ref.invalidate(teacherCoursesProvider(user.uid));
      ref.invalidate(courseProvider(id));
      if (mounted) context.go('/teacher/courses/$id');
    } on CourseFailure catch (failure) {
      if (mounted) setState(() => _error = failure.message);
    } on FormatException {
      if (mounted) setState(() => _error = 'Enter a valid price amount.');
    } on FirebaseException {
      if (mounted) {
        setState(() => _error = 'The course could not be saved. Try again.');
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final courseState = widget.courseId == null
        ? null
        : ref.watch(courseProvider(widget.courseId!));

    if (courseState != null) {
      return courseState.when(
        loading: () =>
            const Scaffold(body: Center(child: CircularProgressIndicator())),
        error: (error, stackTrace) => Scaffold(
          appBar: AppBar(title: const Text('Edit course')),
          body: const Center(child: Text('Course could not be loaded.')),
        ),
        data: (course) {
          _initialize(course);
          return _buildForm(context);
        },
      );
    }

    return _buildForm(context);
  }

  Widget _buildForm(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.courseId == null ? 'Create course' : 'Edit course'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _ThumbnailPicker(
                image: _thumbnail,
                thumbnailUrl: _currentThumbnailUrl,
                onTap: _isSaving ? null : _pickThumbnail,
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Course title'),
                textCapitalization: TextCapitalization.sentences,
                maxLength: 120,
                validator: _requiredValidator,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(labelText: 'Description'),
                textCapitalization: TextCapitalization.sentences,
                minLines: 3,
                maxLines: 6,
                maxLength: 4000,
                validator: _requiredValidator,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _categoryController,
                decoration: const InputDecoration(labelText: 'Category'),
                textCapitalization: TextCapitalization.words,
                maxLength: 60,
                validator: _requiredValidator,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _priceController,
                decoration: const InputDecoration(
                  labelText: 'Price amount',
                  helperText: 'Enter 0 for a free course.',
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: _priceValidator,
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _isSaving ? null : _save,
                child: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Save draft'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String? _requiredValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'This field is required.';
    }
    return null;
  }

  String? _priceValidator(String? value) {
    final price = double.tryParse(value?.trim() ?? '');
    if (price == null || !price.isFinite || price < 0 || price > 1000000) {
      return 'Enter an amount between 0 and 1,000,000.';
    }
    return null;
  }
}

class _ThumbnailPicker extends StatelessWidget {
  const _ThumbnailPicker({
    required this.image,
    required this.thumbnailUrl,
    required this.onTap,
  });

  final XFile? image;
  final String? thumbnailUrl;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 180,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(16),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (image != null)
              FutureBuilder(
                future: image!.readAsBytes(),
                builder: (context, snapshot) {
                  if (snapshot.data case final bytes?) {
                    return Image.memory(bytes, fit: BoxFit.cover);
                  }
                  return const Center(child: CircularProgressIndicator());
                },
              )
            else if (thumbnailUrl != null)
              Image.network(
                thumbnailUrl!,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    const Icon(Icons.image_outlined, size: 44),
              )
            else
              const Icon(Icons.add_photo_alternate_outlined, size: 44),
            Align(
              alignment: Alignment.bottomCenter,
              child: ColoredBox(
                color: const Color(0x99000000),
                child: SizedBox(
                  width: double.infinity,
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Text(
                      image == null ? 'Choose course thumbnail' : image!.name,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

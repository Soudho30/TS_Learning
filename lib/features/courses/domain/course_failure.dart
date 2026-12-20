class CourseFailure implements Exception {
  const CourseFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

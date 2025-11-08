class Course {
  final String courseCode;
  final String courseTitle;

  const Course({required this.courseCode, required this.courseTitle});

  String get displayValue => '$courseCode - $courseTitle';
}
const List<Course> allCourses = [
  Course(courseCode: "BCHY101L", courseTitle: "Engineering Chemistry"),
  Course(courseCode: "BCHY101P", courseTitle: "Engineering Chemistry Lab"),
  Course(courseCode: "BMAT101L", courseTitle: "Calculus"),
  Course(courseCode: "BMAT101P", courseTitle: "Calculus Lab"),
  Course(courseCode: "BCSE101E", courseTitle: "Computer Programming: Python"),
  Course(courseCode: "BCSE102L", courseTitle: "Structured and Object-Oriented Programming"),
  Course(courseCode: "BCSE301L", courseTitle: "Software Engineering"),
  Course(courseCode: "BCSE302L", courseTitle: "Database Systems"),
  Course(courseCode: "BCSE303L", courseTitle: "Operating Systems"),
  Course(courseCode: "BCSE308L", courseTitle: "Computer Networks"),
  Course(courseCode: "BENG101N", courseTitle: "Effective English Communication"),
];
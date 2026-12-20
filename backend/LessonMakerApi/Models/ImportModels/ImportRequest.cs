using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace LessonMakerApi.Models.ImportModels
{
    public class ImportRequest
    {
        public string SessionTitle { get; set; }

        public List<CourseRecord> Courses { get; set; }

        public List<TeacherRecord> Teachers { get; set; }

        public List<StudentRecord> Students { get; set; }
    }

    public class CourseRecord
    {
        public string CourseCode { get; set; }
        public string CourseName { get; set; }
    }

    public class TeacherRecord
    {
        public string TeacherId { get; set; }
        public string TeacherName { get; set; }
        public string Email { get; set; }
        public string Password { get; set; }
        public string CourseCode { get; set; }
    }

    public class StudentRecord
    {
        public string StudentId { get; set; }
        public string StudentName { get; set; }
        public string Email { get; set; }
        public string Password { get; set; }
        public string CourseCode { get; set; }
        public string TeacherId { get; set; }
        public decimal CGPA { get; set; }
    }
}
using LessonMakerApi.Models;
using LessonMakerApi.Models.ImportModels;
using Microsoft.Ajax.Utilities;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Web.Http;

namespace LessonMakerApi.Controllers.DataCell
{
    public class DataCellController : ApiController
    {
       LessonMakerEntities db = new LessonMakerEntities();

        [HttpPost]

        public IHttpActionResult importData(ImportRequest request)
        {
            var semester = db.Semesters.FirstOrDefault(
                s => s.semesterName == request.SessionTitle
            );
            if (semester == null)
            {
                semester = new Semester
                {
                    semesterName = request.SessionTitle
                };

                db.Semesters.Add(semester);
            }
            foreach (var older in db.Semesters.ToList())
            {
                older.isCurrent = false;
            }
            semester.isCurrent = true;
            db.SaveChanges();
            int semesterId = semester.semesterId;


            foreach (var c in request.Courses)
            {
                var course = db.Courses.FirstOrDefault(co =>
                    co.CourseCode == c.CourseCode
                );

                if (course == null)
                {
                    course = new LessonMakerApi.Models.Course
                    {
                        CourseCode = c.CourseCode,
                        CourseName = c.CourseName
                    };

                    db.Courses.Add(course);
                    db.SaveChanges();
                }
                else
                {
                    course.CourseName = c.CourseName;
                    db.SaveChanges();
                }
            }






            foreach (var t in request.Teachers)
            {
                var teacher = db.Teachers.FirstOrDefault(te =>
                    te.TeacherCode == t.TeacherId
                );

                if (teacher == null)
                {
                    teacher = new LessonMakerApi.Models.Teacher
                    {
                        TeacherCode = t.TeacherId,
                        TeacherName = t.TeacherName,
                        Email = t.Email,
                        Password = t.Password

                    };

                    db.Teachers.Add(teacher);
                    db.SaveChanges();
                }
            }






            foreach (var s in request.Students)
            {
                var student = db.Students.FirstOrDefault(st =>
                    st.AridNo == s.StudentId
                );

                if (student == null)
                {
                    student = new LessonMakerApi.Models.Student
                    {
                        AridNo = s.StudentId,
                        StudentName = s.StudentName,
                        Email = s.Email,
                        CGPA = s.CGPA,
                        Password = s.Password
                    };

                    db.Students.Add(student);
                    db.SaveChanges();
                }
                else
                {
                    student.CGPA = s.CGPA;
                    db.SaveChanges();
                }
            }






            foreach (var t in request.Teachers)
            {
                var teacher = db.Teachers.FirstOrDefault(te =>
                    te.TeacherCode == t.TeacherId
                );

                var course = db.Courses.FirstOrDefault(co =>
                    co.CourseCode == t.CourseCode
                );

                if (teacher == null || course == null)
                {
                    return Ok(new
                    {
                        status = "0",
                        message = "Teacher or Course not found: " + t.TeacherId
                    });
                }

                var assignment = db.TeacherAssignments.FirstOrDefault(a =>
                    a.TeacherId == teacher.TeacherId &&
                    a.CourseId == course.CourseId &&
                    a.SemesterId == semesterId
                );

                if (assignment == null)
                {
                    assignment = new TeacherAssignment
                    {
                        TeacherId = teacher.TeacherId,
                        CourseId = course.CourseId,
                        SemesterId = semesterId
                    };

                    db.TeacherAssignments.Add(assignment);
                }
            }

            db.SaveChanges();




            foreach (var s in request.Students)
            {
                var student = db.Students.FirstOrDefault(st =>
                    st.AridNo == s.StudentId
                );

                var teacher = db.Teachers.FirstOrDefault(te =>
                    te.TeacherCode == s.TeacherId
                );

                var course = db.Courses.FirstOrDefault(co =>
                    co.CourseCode == s.CourseCode
                );

                if (student == null || teacher == null || course == null)
                {
                    return Ok(new
                    {
                        status = "0",
                        message = "Student, Teacher or Course not found: " + s.StudentId
                    });
                }

                var assignment = db.StudentAssignments.FirstOrDefault(a =>
                    a.StudentId == student.StudentId &&
                    a.TeacherId == teacher.TeacherId &&
                    a.CourseId == course.CourseId &&
                    a.SemesterId == semesterId
                );

                if (assignment == null)
                {
                    assignment = new StudentAssignment
                    {
                        StudentId = student.StudentId,
                        TeacherId = teacher.TeacherId,
                        CourseId = course.CourseId,
                        SemesterId = semesterId
                    };

                    db.StudentAssignments.Add(assignment);
                }
            }

            db.SaveChanges();



            return Ok(new
            {
                status = "1",
                message = "Data Added successfully",

            });
        }


    }
}

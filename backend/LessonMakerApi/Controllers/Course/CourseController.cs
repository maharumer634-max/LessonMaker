using LessonMakerApi.Models;
using LessonMakerApi.Models.Helper;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Web.Http;

namespace LessonMakerApi.Controllers.Course
{
    public class CourseController : ApiController
    {
        LessonMakerEntities db = new LessonMakerEntities();

        [HttpGet]
        public IHttpActionResult getAllowStudents(int teacherId, int? courseId = null)
        {
            var students = db.Students
                .Where(s => !db.CourseAccesses.Any(c =>
                    c.StudentId == s.StudentId &&
                    c.GrantedByTeacherId == teacherId &&
                    c.IsActive == true &&
                    (courseId == null || c.CourseId == courseId)
                ))
                .Select(s => new
                {
                    studentId = s.StudentId,
                    aridNo = s.AridNo,
                    studentName = s.StudentName
                })
                .ToList();

            return Ok(new
            {
                status = "1",
                message = "Students retrived successfully",
                data = students
            });
        }

        [HttpGet]
        public IHttpActionResult getAllowedStudents(int teacherId, int? courseId = null)
        {
            var students = (from student in db.Students
                            join
                            access in db.CourseAccesses on
                            student.StudentId equals access.StudentId
                            join
                           course in db.Courses on access.CourseId equals course.CourseId
                            where access.GrantedByTeacherId == teacherId &&
                            access.IsActive == true && (courseId == null || access.CourseId == courseId)
                            select new
                            {

                                studentId = student.StudentId,
                                aridNo = student.AridNo,
                                studentName = student.StudentName,
                                accessId = access.CourseAccessId,
                                courseName = course.CourseName,
                            }).ToList();

            return Ok(new
            {
                status = "1",
                message = "Students retrived successfully",
                data = students
            });
        }


        [HttpPost]
        public IHttpActionResult allowAccess(int teacherId, int courseId, int studentId)
        {
            var semester = db.Semesters.FirstOrDefault(s =>
                s.isCurrent == true);

            if (semester == null)
            {
                return Ok(new
                {
                    status = "0",
                    message = "Current semester not found"
                });
            }

            var course = db.Courses.FirstOrDefault(c =>
                c.CourseId == courseId);

            if (course == null)
            {
                return Ok(new
                {
                    status = "0",
                    message = "Course not found"
                });
            }

            var courseAccess = db.CourseAccesses.FirstOrDefault(a =>
                a.CourseId == courseId &&
                a.StudentId == studentId &&
                a.GrantedByTeacherId == teacherId);

            if (courseAccess != null && courseAccess.IsActive == true)
            {
                return Ok(new
                {
                    status = "0",
                    message = "Already course access"
                });
            }

            if (courseAccess == null)
            {
                courseAccess = new CourseAccess
                {
                    CourseId = courseId,
                    SemesterId = semester.semesterId,
                    GrantedByTeacherId = teacherId,
                    StudentId = studentId,
                    IsActive = true,
                    CreatedAt = DateTime.UtcNow
                };

                db.CourseAccesses.Add(courseAccess);
            }
            else
            {
                courseAccess.IsActive = true;
                courseAccess.SemesterId = semester.semesterId;
                courseAccess.CreatedAt = DateTime.UtcNow;

            }

            db.SaveChanges();


            var lessons = db.Lessons.Where(l =>
                l.CourseId == courseId &&
                l.TeacherId == teacherId &&
                (l.IsSharedCopy == false || l.IsSharedCopy == null) &&
                l.StudentId == null).ToList();

            foreach (var lesson in lessons)
            {
                Lesson copiedLesson = new Lesson();

                copiedLesson.TeacherId = lesson.TeacherId;
                copiedLesson.StudentId = studentId;
                copiedLesson.CourseId = lesson.CourseId;
                copiedLesson.LessonTitle = lesson.LessonTitle;
                copiedLesson.LessonContent = lesson.LessonContent;
                copiedLesson.OriginalLessonId = lesson.LessonId;
                copiedLesson.IsSharedCopy = true;
                copiedLesson.CreatedAt = DateTime.UtcNow;

                db.Lessons.Add(copiedLesson);
                db.SaveChanges();

                copiedLesson.LessonContent = LessonImageHelper.CopyImages(
                    lesson.LessonId,
                    copiedLesson.LessonId,
                    copiedLesson.LessonContent,
                    db);

                db.SaveChanges();

                var tocRecords = db.TableOfContents.Where(
               t => t.LessonId == lesson.LessonId
           ).ToList();

                foreach (var toc in tocRecords)
                {
                    TableOfContent copiedToc = new TableOfContent();

                    copiedToc.LessonId = copiedLesson.LessonId;
                    copiedToc.HeadingTitle = toc.HeadingTitle;
                    copiedToc.HeadingLevel = toc.HeadingLevel;
                    copiedToc.HeadingId = toc.HeadingId;
                    copiedToc.SortOrder = toc.SortOrder;

                    db.TableOfContents.Add(copiedToc);
                }


                var keywords = db.LessonKeywords.Where(
                    k => k.LessonId == lesson.LessonId
                ).ToList();

                foreach (var keyword in keywords)
                {
                    LessonKeyword copiedKeyword = new LessonKeyword();

                    copiedKeyword.LessonId = copiedLesson.LessonId;
                    copiedKeyword.Keyword = keyword.Keyword;

                    db.LessonKeywords.Add(copiedKeyword);
                }

                db.SaveChanges();
            }

            return Ok(new
            {
                status = "1",
                message = "Course access permitted successfully"
            });
        }


        [HttpPost]
        public IHttpActionResult revokeAccess(int accessId)
        {
            var courseAccess = db.CourseAccesses.FirstOrDefault(a =>
                a.CourseAccessId == accessId);

            if (courseAccess == null)
            {
                return Ok(new
                {
                    status = "0",
                    message = "No course access found"
                });
            }

            if (courseAccess.IsActive == false)
            {
                return Ok(new
                {
                    status = "0",
                    message = "Access already revoked"
                });
            }

            courseAccess.IsActive = false;
            var lessons = db.Lessons.Where(l =>
                l.CourseId == courseAccess.CourseId &&
                 l.TeacherId == courseAccess.GrantedByTeacherId &&
                  l.StudentId == courseAccess.StudentId &&
                     l.IsSharedCopy == true).ToList();

            foreach (var lesson in lessons)
            {
                db.Lessons.Remove(lesson);
                db.SaveChanges();
            }

            db.SaveChanges();

            return Ok(new
            {
                status = "1",
                message = "Course access revoked successfully"
            });
        }
    }
}

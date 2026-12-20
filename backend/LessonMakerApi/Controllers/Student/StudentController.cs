using LessonMakerApi.Models;
using LessonMakerApi.Models.Helper;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Web.Http;
using static LessonMakerApi.Models.Helper.Create_LessonContentHelper;

namespace LessonMakerApi.Controllers.Student
{
    public class StudentController : ApiController
    {
        LessonMakerEntities db = new LessonMakerEntities();
        [HttpGet]
        public IHttpActionResult studentCourses(int studentId)
        {
            var semester = db.Semesters.FirstOrDefault(s => s.isCurrent == true);

            var courses = (from a in db.StudentAssignments
                           join t in db.Teachers on
                           a.TeacherId equals t.TeacherId
                           join c in db.Courses on
                           a.CourseId equals c.CourseId
                           where a.StudentId == studentId && a.SemesterId == semester.semesterId
                           select new
                           {
                               courseId = a.CourseId,
                               courseCode = c.CourseCode,
                               courseName = c.CourseName,
                               teacherId = t.TeacherId,
                               teacherName = t.TeacherName,
                               lessonCount = db.Lessons.Count(l =>
                               l.CourseId == c.CourseId && l.TeacherId == t.TeacherId && (l.IsSharedCopy == false || l.IsSharedCopy == null))
                           }).ToList();
            if (courses == null || courses.Count == 0)
            {
                return Ok(new
                {
                    status = "0",
                    message = "No Courses Found",
                    data = courses
                });
            }
            else
            {
                return Ok(new
                {
                    status = "1",
                    message = "Courses Retrived SuccessFully",
                    data = courses
                });
            }





        }
        [HttpGet]
        public IHttpActionResult getStudentCoursesLesson(int teacherId, int courseId, string search = null)
        {
            var lessons = (db.Lessons.Where(l =>
            l.CourseId == courseId && l.TeacherId == teacherId
            && (l.IsSharedCopy == false || l.IsSharedCopy == null) &&
            (string.IsNullOrEmpty(search) ||
            db.LessonKeywords.Any(k =>
              k.LessonId == l.LessonId &&
             k.Keyword.ToLower().Contains(search.ToLower())) || l.LessonTitle.ToLower().Contains(search.ToLower()))
            )
                .Select(l => new
                {
                    lessonId = l.LessonId,
                    lessonTitle = l.LessonTitle,
                    studentName = db.Students.Where(s => s.StudentId == l.StudentId)
                                             .Select(s => s.StudentName).FirstOrDefault(),

                    createdAt = l.CreatedAt
                })
                ).ToList();


            if (lessons.Count == 0)
            {
                return Ok(new
                {
                    status = "0",
                    message = "No Lesson Found",
                    data = lessons
                });
            }
            else
            {
                return Ok(new
                {
                    status = "1",
                    message = "Lessons Retrieved Successfully",
                    data = lessons
                });
            }

        }

        [HttpGet]
        public IHttpActionResult getLessonContent(int lessonId)
        {
            var lesson = db.Lessons.FirstOrDefault(l => l.LessonId == lessonId);

            if (lesson == null)
            {
                return Ok(new
                {
                    status = "0",
                    message = "Lesson not found",

                });
            }
            else
            {
                var tableOfContents = db.TableOfContents
                    .Where(t => t.LessonId == lessonId)
                    .OrderBy(t => t.SortOrder)
                    .Select(t => new
                    {
                        headingTitle = t.HeadingTitle,
                        headingLevel = t.HeadingLevel,
                        headingId = t.HeadingId,
                        sortOrder = t.SortOrder
                    }).ToList();
                return Ok(new
                {
                    status = "1",
                    message = "Lesson content retrived successfully",
                    data = new
                    {
                        lessonId = lesson.LessonId,
                        lessonTitle = lesson.LessonTitle,
                        lessonContent = lesson.LessonContent,
                        tableOfContents = tableOfContents
                    }
                });


            }
        }



        [HttpGet]
        public IHttpActionResult getEditCourses(int studentId)
        {
            var data = (from access in db.CourseAccesses
                        join t in db.Teachers
                        on access.GrantedByTeacherId equals t.TeacherId

                        where access.StudentId == studentId &&
                              access.IsActive == true

                        select new
                        {
                            teacherId = t.TeacherId,
                            teacherName = t.TeacherName
                        }).Distinct().ToList();

            if (data.Count == 0)
            {
                return Ok(new
                {
                    status = "0",
                    message = "No course edit access"
                });
            }

            var result = data.Select(t => new
            {
                teacherId = t.teacherId,
                teacherName = t.teacherName,

                courses = (from c in db.Courses
                           join a in db.CourseAccesses
                           on c.CourseId equals a.CourseId

                           where a.StudentId == studentId &&
                                 a.GrantedByTeacherId == t.teacherId &&
                                 a.IsActive == true

                           select new
                           {
                               courseId = c.CourseId,
                               courseCode = c.CourseCode,
                               courseName = c.CourseName,

                               lessonCount = db.Lessons.Count(l =>
                                   l.CourseId == c.CourseId &&
                                   l.TeacherId == t.teacherId &&
                                   l.IsSharedCopy == true &&
                                   l.StudentId == studentId),

                               accessDate = a.CreatedAt
                           }).ToList()

            }).ToList();

            return Ok(new
            {
                status = "1",
                message = "Courses retrieved successfully",
                data = result
            });
        }


        [HttpGet]
        public IHttpActionResult getEditCoursesLesson(int teacherId, int studentId, int courseId, string search = null)
        {
            var lessons = (db.Lessons.Where(l =>
            l.CourseId == courseId && l.TeacherId == teacherId
            && l.IsSharedCopy == true && l.StudentId == studentId &&
            (string.IsNullOrEmpty(search) ||
            db.LessonKeywords.Any(k =>
              k.LessonId == l.LessonId &&

             k.Keyword.ToLower().Contains(search.ToLower())) || l.LessonTitle.ToLower().Contains(search.ToLower()))
            )
                .Select(l => new
                {
                    lessonId = l.LessonId,
                    lessonTitle = l.LessonTitle,
                    createdAt = l.CreatedAt
                })
                ).ToList();


            if (lessons.Count == 0)
            {
                return Ok(new
                {
                    status = "0",
                    message = "No Lesson Found",
                    data = lessons
                });
            }
            else
            {
                return Ok(new
                {
                    status = "1",
                    message = "Lessons Retrieved Successfully",
                    data = lessons
                });
            }

        }


        [HttpPost]
        public IHttpActionResult sendEditRequest(int teacherId, int studentId, int lessonId, AddLessonRequest model)
        {
            try
            {

                var pendingRequest = db.LessonEditRequests.Any(r =>
                    r.LessonId == lessonId &&
                    r.StudentId == studentId &&
                    r.TeacherId == teacherId &&
                    r.Status == "Pending"
                );

                if (pendingRequest)
                {
                    return Ok(new
                    {
                        status = "0",
                        message = "Your previous edit request is still waiting for teacher approval."
                    });
                }

                var lesson = db.Lessons.FirstOrDefault(
                 l => l.LessonId == lessonId);

                if (lesson == null)
                {
                    return Ok(new
                    {
                        status = "0",
                        message = "Lesson not found."
                    });
                }



                // Update headings and keywords
                // Remove old TOC and keyword records first
                var oldToc = db.TableOfContents.Where(
                    t => t.LessonId == lessonId
                ).ToList();

                foreach (var item in oldToc)
                {
                    db.TableOfContents.Remove(item);
                }

                var oldKeywords = db.LessonKeywords.Where(
                    k => k.LessonId == lessonId
                ).ToList();

                foreach (var item in oldKeywords)
                {
                    db.LessonKeywords.Remove(item);
                }

                db.SaveChanges();

                string updatedContent =
                    Create_LessonContentHelper.SaveHeadings(
                        model.content
                        ,
                        lessonId,
                        db
                    );

                // Existing image URLs remain unchanged.
                // Only newly added Base64 images are saved.
                updatedContent = LessonImageHelper.SaveImages(
                    updatedContent,
                    lessonId,
                    db


                );

                lesson.LessonContent = updatedContent;

                db.SaveChanges();



                LessonEditRequest request = new LessonEditRequest();

                request.LessonId = lessonId;
                request.StudentId = studentId;
                request.TeacherId = teacherId;

                request.ProposedContent = model.content;
                request.Status = "Pending";
                request.IsDeferred = false;
                request.RequestedAt = DateTime.UtcNow;

                db.LessonEditRequests.Add(request);

                db.SaveChanges();

                return Ok(new
                {
                    status = "1",
                    message = "Lesson edit request sent successfully.",
                    requestId = request.LessonEditRequestId
                });
            }
            catch (Exception ex)
            {
                return Ok(new
                {
                    status = "0",
                    message = ex.Message
                });
            }
        }
        [HttpGet]
        public IHttpActionResult getMyEditRequests(int studentId)
        {
            var requests = db.LessonEditRequests
                .Where(r => r.StudentId == studentId)
                .OrderByDescending(r => r.RequestedAt)
                .Select(r => new
                {
                    requestId = r.LessonEditRequestId,
                    status = r.Status,
                    lessonTitle = db.Lessons.Where(l => l.LessonId == r.LessonId)
                    .Select(l => l.LessonTitle).FirstOrDefault(),
                    teacherName = db.Teachers.Where(t => t.TeacherId == r.TeacherId)
                    .Select(t => t.TeacherName).FirstOrDefault(),
                    courseCode = db.Courses.Where(c => c.CourseId == db.Lessons.Where(l => l.LessonId == r.LessonId)
                                            .Select(l => l.CourseId).FirstOrDefault())
                                            .Select(c => c.CourseCode).FirstOrDefault(),
                    comment = r.ReviewComment,
                    requestAt = r.RequestedAt,
                    reviewedAt = r.ReviewedAt

                }).ToList();
            if (requests == null || requests.Count == 0)
            {
                return Ok(new
                {
                    status = "0",
                    message = "No edit requests found.",
                    data = requests
                });

            }
            else
            {
                return Ok(new
                {
                    status = "1",
                    message = " Edit requests retrived successfully.",
                    data = requests
                });

            }
        }
    }
}

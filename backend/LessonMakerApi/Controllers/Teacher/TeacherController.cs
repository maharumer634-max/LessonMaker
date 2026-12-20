using LessonMakerApi.Models;
using LessonMakerApi.Models.Helper;
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Net.Http.Headers;
using System.Web;
using System.Web.Http;
using static LessonMakerApi.Models.Helper.Create_LessonContentHelper;

namespace LessonMakerApi.Controllers.Teacher
{
    public class TeacherController : ApiController
    {
        LessonMakerEntities db = new LessonMakerEntities();

        [HttpGet]
        public IHttpActionResult teacherCourses(int teacherId)
        {
            var semester = db.Semesters.FirstOrDefault(s => s.isCurrent == true);

            var courses = (from a in db.TeacherAssignments
                           join c in db.Courses on
                           a.CourseId equals c.CourseId
                           where a.TeacherId == teacherId &&
                           a.SemesterId == semester.semesterId
                           select new
                           {
                               courseId = c.CourseId,
                               courseCode = c.CourseCode,
                               courseName = c.CourseName,
                               lessonCount = db.Lessons.Count(l =>

                               l.CourseId == c.CourseId && l.TeacherId == teacherId && (l.IsSharedCopy == false || l.IsSharedCopy == null))
                           }
                           ).ToList();

            if (courses.Count == 0)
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
        public IHttpActionResult colleaguesCourses(int teacherId)
        {
            var semester = db.Semesters.FirstOrDefault(s => s.isCurrent == true);
            var courses = (from a in db.TeacherAssignments
                           join c in db.Courses on
                           a.CourseId equals c.CourseId
                           where a.TeacherId != teacherId &&
                           a.SemesterId == semester.semesterId
                           select new
                           {
                               courseId = c.CourseId,
                               courseCode = c.CourseCode,
                               courseName = c.CourseName,
                               techerId = db.Teachers
                               .Where(t => t.TeacherId == a.TeacherId)
                               .Select(t => t.TeacherId)
                               .FirstOrDefault(),
                               teacherName = db.Teachers
                               .Where(t => t.TeacherId == a.TeacherId)
                               .Select(t => t.TeacherName)
                               .FirstOrDefault(),

                               lessonCount = db.Lessons.Count(l =>
                             l.CourseId == c.CourseId &&
                             l.TeacherId == a.TeacherId &&
                             (l.IsSharedCopy == false ||
                              l.IsSharedCopy == null) &&
                             l.StudentId == null)

                           }
                          ).ToList();

            if (courses.Count == 0)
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

        // Colleague course sharing
        [HttpGet]
              public IHttpActionResult getApprovedColleagueCourses(int teacherId)
              {
                  var currentSemester = db.Semesters
                          .FirstOrDefault(s => s.isCurrent == true);

                  if (currentSemester == null)
                  {
                      return Ok(new
                      {
                          status = "0",
                          message = "No current semester found."
                      });
                  }
                  int semesterId = currentSemester.semesterId;

                  var courses = db.ColleagueCourseRequests
                      .Where(r =>
                          r.RequestingTeacherId == teacherId &&
                          r.SemesterId == semesterId &&
                          r.Status == "Approved")
                      .OrderByDescending(r => r.RequestDate)
                      .Select(r => new
                      {
                          requestId = r.RequestId,
                          courseId = r.CourseId,
                          courseCode = db.Courses.Where(c => c.CourseId == r.CourseId)
                              .Select(c => c.CourseCode).FirstOrDefault(),
                          courseName = db.Courses.Where(c => c.CourseId == r.CourseId)
                              .Select(c => c.CourseName).FirstOrDefault(),
                          courseOwnerTeacherId = r.CourseOwnerTeacherId,
                          courseOwnerTeacherName = db.Teachers
                              .Where(t => t.TeacherId == r.CourseOwnerTeacherId)
                              .Select(t => t.TeacherName).FirstOrDefault(),
                          requestDate = r.RequestDate,
                          lessonCount = db.Lessons
                              .Count(cl => cl.CourseId==r.CourseId && cl.TeacherId==r.CourseOwnerTeacherId && (cl.IsSharedCopy==null || cl.IsSharedCopy==false))
                      })
                      .ToList();

                  if (courses.Count == 0)
                  {
                      return Ok(new
                      {
                          status = "0",
                          message = "No colleague courses found.",
                          data = courses
                      });
                  }
                  else
                  {
                      return Ok(new
                      {
                          status = "1",
                          message = "Colleague courses retrieved successfully.",
                          data = courses
                      });
                  }

              }




              [HttpGet]
              public IHttpActionResult getSameCourseTeachers(int teacherId)
              {
                  try
                  {
                      var currentSemester = db.Semesters
                          .FirstOrDefault(s => s.isCurrent == true);

                      if (currentSemester == null)
                      {
                          return Ok(new
                          {
                              status = "0",
                              message = "No current semester found."
                          });
                      }

                      int semesterId = currentSemester.semesterId;

                      var colleagues = (
                          from my in db.TeacherAssignments

                          join other in db.TeacherAssignments
                              on my.CourseId equals other.CourseId

                          join c in db.Courses
                              on my.CourseId equals c.CourseId

                          join t in db.Teachers
                              on other.TeacherId equals t.TeacherId

                          where my.TeacherId == teacherId
                                && my.SemesterId == semesterId
                                && other.SemesterId == semesterId
                                && other.TeacherId != teacherId

                          select new
                          {
                              courseId = c.CourseId,
                              courseCode = c.CourseCode,
                              courseName = c.CourseName,

                              teacherId = t.TeacherId,
                              teacherName = t.TeacherName,

                              lessonCount = db.Lessons.Count(l =>
                                  l.CourseId == my.CourseId &&
                                  l.TeacherId == other.TeacherId &&
                                  (l.IsSharedCopy == false ||
                                   l.IsSharedCopy == null)
                              )
                          }
                      ).ToList();


                      var uniqueColleagues = colleagues
                          .GroupBy(x => new
                          {
                              x.courseId,
                              x.teacherId
                          })
                          .Select(g => g.First())
                          .ToList();


                      var requests = db.ColleagueCourseRequests
                          .Where(r =>
                              r.RequestingTeacherId == teacherId &&
                              r.SemesterId == semesterId)
                          .ToList();

                      var data = uniqueColleagues.Select(x =>
                      {
                          var request = requests
                              .Where(r =>
                                  r.CourseOwnerTeacherId == x.teacherId &&
                                  r.CourseId == x.courseId)
                              .OrderByDescending(r => r.RequestDate)
                              .ThenByDescending(r => r.RequestId)
                              .FirstOrDefault();

                          return new
                          {
                              courseId = x.courseId,
                              courseCode = x.courseCode,
                              courseName = x.courseName,

                              teacherId = x.teacherId,
                              teacherName = x.teacherName,

                              lessonCount = x.lessonCount,

                              requestId = request == null
                                  ? (int?)null
                                  : request.RequestId,

                              requestStatus = request == null
                                  ? null
                                  : request.Status
                          };
                      })
                      .Where(x =>
                          !string.Equals(
                              (x.requestStatus ?? "").Trim(),
                              "Approved",
                              StringComparison.OrdinalIgnoreCase
                          ))
                      .ToList();

                      if (data.Count == 0)
                      {
                          return Ok(new
                          {
                              status = "0",
                              message = "No colleague teachers found.",
                              data = data
                          });
                      }

                      return Ok(new
                      {
                          status = "1",
                          message = "Colleague teachers retrieved successfully.",
                          data = data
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
              public IHttpActionResult getColleagueCourseRequests(int teacherId)
              {
                  try
                  {
                      var semester = db.Semesters
                          .FirstOrDefault(s => s.isCurrent == true);

                      if (semester == null)
                      {
                          return Ok(new
                          {
                              status = "0",
                              message = "No current semester found."
                          });
                      }

                      var requests = db.ColleagueCourseRequests
                          .Where(r =>
                              r.CourseOwnerTeacherId == teacherId &&
                              r.SemesterId == semester.semesterId && r.Status == "Pending")
                          .OrderByDescending(r => r.RequestDate)
                          .Select(r => new
                          {
                              requestId = r.RequestId,

                              requestingTeacherId = r.RequestingTeacherId,

                              requestingTeacherName = db.Teachers
                                  .Where(t => t.TeacherId == r.RequestingTeacherId)
                                  .Select(t => t.TeacherName)
                                  .FirstOrDefault(),

                              courseId = r.CourseId,

                              courseCode = db.Courses
                                  .Where(c => c.CourseId == r.CourseId)
                                  .Select(c => c.CourseCode)
                                  .FirstOrDefault(),

                              courseName = db.Courses
                                  .Where(c => c.CourseId == r.CourseId)
                                  .Select(c => c.CourseName)
                                  .FirstOrDefault(),

                              requestDate = r.RequestDate,
                              requestStatus = r.Status
                          })
                          .ToList();

                      return Ok(new
                      {
                          status = "1",
                          message = "Requests retrieved successfully.",
                          data = requests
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


              [HttpPost]
              public IHttpActionResult sendColleagueCourseRequest(
                  int teacherId,
                  int courseId,
                  int courseOwnerTeacherId)
              {
                  try
                  {
                      var semester = db.Semesters
                          .FirstOrDefault(s => s.isCurrent == true);

                      if (semester == null)
                    return Ok(new { status = "0", message = "No current semester found." });

                var assignments = db.TeacherAssignments.Where(a =>
                    a.SemesterId == semester.semesterId && a.CourseId == courseId);
                if (teacherId == courseOwnerTeacherId ||
                    !assignments.Any(a => a.TeacherId == teacherId) ||
                    !assignments.Any(a => a.TeacherId == courseOwnerTeacherId))
                    return Ok(new { status = "0", message = "Both teachers must teach this course." });

                var existingRequest = db.ColleagueCourseRequests
                          .FirstOrDefault(r =>
                              r.RequestingTeacherId == teacherId &&
                              r.CourseOwnerTeacherId == courseOwnerTeacherId &&
                              r.CourseId == courseId &&
                              r.SemesterId == semester.semesterId &&
                              (r.Status == "Pending" || r.Status == "Approved"));

                      if (existingRequest != null)
                      {
                          return Ok(new
                          {
                              status = "0",
                              message = "Request already exists."
                          });
                      }

                      var request = new ColleagueCourseRequest
                      {
                          RequestingTeacherId = teacherId,
                          CourseOwnerTeacherId = courseOwnerTeacherId,
                          CourseId = courseId,
                          SemesterId = semester.semesterId,
                          Status = "Pending",
                          RequestDate = DateTime.UtcNow
                      };

                      db.ColleagueCourseRequests.Add(request);
                      db.SaveChanges();

                      return Ok(new
                      {
                          status = "1",
                          message = "Request sent successfully.",
                          requestId = request.RequestId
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


              [HttpPost]
              public IHttpActionResult acceptColleagueCourseRequest(
                             int requestId,
                          int teacherId)
                         {
                  try
                  {
                      var currentSemesterId = db.Semesters
                          .Where(s => s.isCurrent == true)
                          .Select(s => (int?)s.semesterId)
                          .FirstOrDefault();

                      if (!currentSemesterId.HasValue)
                          return Ok(new { status = "0", message = "No current semester found." });

                      int semesterId = currentSemesterId.Value;
                      var request = db.ColleagueCourseRequests.FirstOrDefault(r =>
                          r.RequestId == requestId &&
                          r.CourseOwnerTeacherId == teacherId &&
                          r.SemesterId == semesterId);

                      if (request == null)
                      {
                          return Ok(new
                          {
                              status = "0",
                              message = "Request not found."
                          });
                      }

                      if (request.Status != "Pending")
                      {
                          return Ok(new
                          {
                              status = "0",
                              message = "Request has already been reviewed."
                          });
                      }



                      request.Status = "Approved";

                      db.SaveChanges();

                      return Ok(new
                      {
                          status = "1",
                          message = "Course access approved.",

                      });
                  }
                  catch (Exception ex)
                  {


                      return Ok(new
                      {
                          status = "0",
                          message = "Request could not be approved: " + ex.Message
                      });
                  }
              }




              [HttpPost]
              public IHttpActionResult rejectColleagueCourseRequest(
                  int requestId,
                  int teacherId)
              {
                  try
                  {
                      var currentSemesterId = db.Semesters
                          .Where(s => s.isCurrent == true)
                          .Select(s => (int?)s.semesterId)
                          .FirstOrDefault();

                      if (!currentSemesterId.HasValue)
                          return Ok(new { status = "0", message = "No current semester found." });

                      int semesterId = currentSemesterId.Value;
                      var request = db.ColleagueCourseRequests.FirstOrDefault(r =>
                          r.RequestId == requestId &&
                          r.CourseOwnerTeacherId == teacherId &&
                          r.SemesterId == semesterId);

                      if (request == null)
                      {
                          return Ok(new
                          {
                              status = "0",
                              message = "Request not found."
                          });
                      }

                      if (request.Status != "Pending")
                      {
                          return Ok(new
                          {
                              status = "0",
                              message = "Request has already been reviewed."
                          });
                      }

                      request.Status = "Rejected";

                      db.SaveChanges();

                      return Ok(new
                      {
                          status = "1",
                          message = "Request rejected successfully."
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
        public IHttpActionResult archivedCourses(int teacherId)
        {
            var currentSemester = db.Semesters.FirstOrDefault(s => s.isCurrent == true);

            var courses = (from a in db.TeacherAssignments
                           join c in db.Courses on a.CourseId equals c.CourseId
                           where a.TeacherId == teacherId &&
                           a.SemesterId != currentSemester.semesterId &&
                           !db.TeacherAssignments.Any(current =>
                           current.TeacherId == teacherId &&
                           current.CourseId == c.CourseId &&
                           current.SemesterId == currentSemester.semesterId)
                           select new
                           {
                               courseId = c.CourseId,
                               courseCode = c.CourseCode,
                               courseName = c.CourseName,
                               lessonCount = db.Lessons.Count(l =>

                               l.CourseId == c.CourseId && l.TeacherId == teacherId && (l.IsSharedCopy == false || l.IsSharedCopy == null))
                           }).ToList();
            if (courses.Count == 0 || courses == null)
            {
                return Ok(new
                {
                    status = "0",
                    message = "No courses found"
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

        public IHttpActionResult getCourseLessons(int teacherId, int courseId)
        {
            var lessons = db.Lessons.Where(l =>
            l.CourseId == courseId && l.TeacherId == teacherId &&
            (l.IsSharedCopy == false || l.IsSharedCopy == null))
                 .Select(l => new
                 {
                     lessonId = l.LessonId,
                     lessonTitle = l.LessonTitle,
                     studentName = db.Students.Where(s => s.StudentId == l.StudentId)
                                             .Select(s => s.StudentName).FirstOrDefault(),
                     createdAt = l.CreatedAt
                 }).ToList();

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
        public IHttpActionResult getMyLessonsEditRequests(int teacherId)
        {
            var requests = db.LessonEditRequests
                .Where(r => r.TeacherId == teacherId && (r.IsDeferred == false || r.IsDeferred == null) && r.Status == "Pending")
                .OrderByDescending(r => r.RequestedAt)
                .Select(r => new
                {
                    requestId = r.LessonEditRequestId,
                    lessonId = db.Lessons.Where(l => l.LessonId == r.LessonId)
                    .Select(l => l.LessonId).FirstOrDefault(),


                    lessonTitle = db.Lessons.Where(l => l.LessonId == r.LessonId)
                    .Select(l => l.LessonTitle).FirstOrDefault(),

                    studentId = db.Students.Where(s => s.StudentId == r.StudentId)
                    .Select(s => s.StudentId).FirstOrDefault(),

                    studentName = db.Students.Where(s => s.StudentId == r.StudentId)
                    .Select(s => s.StudentName).FirstOrDefault(),
                    aridNo = db.Students.Where(s => s.StudentId == r.StudentId)
                    .Select(s => s.AridNo).FirstOrDefault(),
                    courseCode = db.Courses.Where(c => c.CourseId == db.Lessons.Where(l => l.LessonId == r.LessonId)
                                            .Select(l => l.CourseId).FirstOrDefault())
                                            .Select(c => c.CourseCode).FirstOrDefault(),
                    courseName = db.Courses.Where(c => c.CourseId == db.Lessons.Where(l => l.LessonId == r.LessonId)
                   .Select(l => l.CourseId).FirstOrDefault())
                                            .Select(c => c.CourseName).FirstOrDefault(),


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
        [HttpPost]
        public IHttpActionResult moveEditRequestToApprovals(int editRequestId)
        {
            var request = db.LessonEditRequests.FirstOrDefault(r => r.LessonEditRequestId == editRequestId);
            if (request == null)
            {
                return Ok(new
                {
                    status = "0",
                    message = "No request found.",
                });
            }
            else
            {
                request.IsDeferred = true;
                db.SaveChanges();
                return Ok(new
                {
                    status = "1",
                    message = "Request move to notes for approval successfully.",
                });

            }
        }

        [HttpGet]
        public IHttpActionResult getNotesForApproval(int teacherId)
        {
            var requests = db.LessonEditRequests
                .Where(r => r.TeacherId == teacherId && r.IsDeferred == true && r.Status == "Pending")
                .OrderByDescending(r => r.RequestedAt)
                .Select(r => new
                {
                    requestId = r.LessonEditRequestId,
                    lessonId = db.Lessons.Where(l => l.LessonId == r.LessonId)
                    .Select(l => l.LessonId).FirstOrDefault(),
                    lessonTitle = db.Lessons.Where(l => l.LessonId == r.LessonId)
                    .Select(l => l.LessonTitle).FirstOrDefault(),
                    studentId = db.Students.Where(s => s.StudentId == r.StudentId)
                    .Select(s => s.StudentId).FirstOrDefault(),
                    studentName = db.Students.Where(s => s.StudentId == r.StudentId)
                    .Select(s => s.StudentName).FirstOrDefault(),
                    aridNo = db.Students.Where(s => s.StudentId == r.StudentId)
                    .Select(s => s.AridNo).FirstOrDefault(),
                    courseCode = db.Courses.Where(c => c.CourseId == db.Lessons.Where(l => l.LessonId == r.LessonId)
                                            .Select(l => l.CourseId).FirstOrDefault())
                                            .Select(c => c.CourseCode).FirstOrDefault(),
                    courseName = db.Courses.Where(c => c.CourseId == db.Lessons.Where(l => l.LessonId == r.LessonId)
                   .Select(l => l.CourseId).FirstOrDefault())
                                            .Select(c => c.CourseName).FirstOrDefault(),


                }).ToList();
            if (requests == null || requests.Count == 0)
            {
                return Ok(new
                {
                    status = "0",
                    message = "No notes for approval found.",
                    data = requests
                });

            }
            else
            {
                return Ok(new
                {
                    status = "1",
                    message = "Notes for approval retrived successfully.",
                    data = requests

                });

            }
        }

        [HttpPost]
        public IHttpActionResult acceptEditRequest(int requestId, int teacherId, int studentId)
        {
            try
            {
                var request = db.LessonEditRequests.FirstOrDefault(r =>
                    r.LessonEditRequestId == requestId &&
                    r.TeacherId == teacherId &&
                    r.StudentId == studentId);

                if (request == null)
                {
                    return Ok(new
                    {
                        status = "0",
                        message = "No edit request found."
                    });
                }

                if (request.Status != "Pending")
                {
                    return Ok(new
                    {
                        status = "0",
                        message = "This request has already been reviewed."
                    });
                }


                var studentLesson = db.Lessons.FirstOrDefault(l =>
                    l.LessonId == request.LessonId &&
                    l.TeacherId == teacherId &&
                    l.StudentId == studentId &&
                    l.IsSharedCopy == true);

                if (studentLesson == null)
                {
                    return Ok(new
                    {
                        status = "0",
                        message = "Student lesson not found."
                    });
                }



                int originalLessonId = studentLesson.OriginalLessonId.Value;


                var lesson = db.Lessons.FirstOrDefault(l =>
                    l.OriginalLessonId == originalLessonId &&
                    l.TeacherId == teacherId &&
                    l.StudentId == studentId &&
                    (l.IsSharedCopy == false || l.IsSharedCopy == null));

                if (lesson == null)
                {

                    lesson = new Lesson();

                    lesson.TeacherId = teacherId;
                    lesson.StudentId = studentId;
                    lesson.CourseId = studentLesson.CourseId;
                    lesson.LessonTitle = studentLesson.LessonTitle;
                    lesson.OriginalLessonId = originalLessonId;
                    lesson.LessonContent = "";
                    lesson.IsSharedCopy = false;
                    lesson.CreatedAt = DateTime.UtcNow;

                    db.Lessons.Add(lesson);
                    db.SaveChanges();
                }
                else
                {

                    lesson.LessonTitle = studentLesson.LessonTitle;

                    // Remove old TOC
                    var oldToc = db.TableOfContents.Where(
                        t => t.LessonId == lesson.LessonId
                    ).ToList();

                    foreach (var item in oldToc)
                    {
                        db.TableOfContents.Remove(item);
                    }

                    // Remove old keywords
                    var oldKeywords = db.LessonKeywords.Where(
                        k => k.LessonId == lesson.LessonId
                    ).ToList();

                    foreach (var item in oldKeywords)
                    {
                        db.LessonKeywords.Remove(item);
                    }

                    db.SaveChanges();
                }


                string updatedContent =
                    Create_LessonContentHelper.SaveHeadings(
                        request.ProposedContent,
                        lesson.LessonId,
                        db
                    );

                updatedContent = LessonImageHelper.SaveImages(
                    updatedContent,
                    lesson.LessonId,
                    db
                );

                lesson.LessonContent = updatedContent;

                db.SaveChanges();


                request.Status = "Approved";
                request.ReviewedAt = DateTime.UtcNow;

                db.SaveChanges();

                return Ok(new
                {
                    status = "1",
                    message = "Edit request approved successfully.",
                    lessonId = lesson.LessonId
                });
            }
            catch (Exception ex)
            {
                return Ok(new
                {
                    status = "0",
                    message = "Edit request could not be approved: " + ex.Message
                });
            }
        }



        [HttpPost]
        public IHttpActionResult rejectEditRequest(int requestId, string reason)
        {
            var request = db.LessonEditRequests.FirstOrDefault(r => r.LessonEditRequestId == requestId);
            if (request == null)
            {
                return Ok(new
                {

                    status = "0",
                    message = "No edit request found.",

                });
            }
            else
            {
                request.ReviewedAt = DateTime.UtcNow;
                request.Status = "Rejected";
                request.ReviewComment = reason;
                db.SaveChanges();
                return Ok(new
                {
                    status = "1",
                    message = "Reject the edit request.",

                });

            }
        }
        [HttpPost]
        public IHttpActionResult addLesson(int teacherId, int courseId, AddLessonRequest req)
        {

            try
            {
                Lesson lesson = new Lesson();

                lesson.TeacherId = teacherId;

                lesson.CourseId = courseId;
                lesson.LessonTitle = req.title;
                lesson.LessonContent = "";
                lesson.IsSharedCopy = false;
                lesson.CreatedAt = DateTime.UtcNow;

                db.Lessons.Add(lesson);


                db.SaveChanges();
                string updatedContent =
                   Create_LessonContentHelper.SaveHeadings(
                       req.content,
                        lesson.LessonId,
                        db
                    );

                updatedContent = LessonImageHelper.SaveImages(
                updatedContent, lesson.LessonId, db);


                lesson.LessonContent = updatedContent;

                db.SaveChanges();



                return Ok(new
                {
                    status = "1",
                    message = "Lesson added successfully.",


                });

            }
            catch (Exception ex)
            {


                return Ok(new
                {
                    status = "0",
                    message = "Lesson could not be added: " + ex.Message
                });
            }


        }
        [HttpPost]
        public IHttpActionResult deleteLesson(int lessonId)
        {
            var lesson = db.Lessons.FirstOrDefault(l =>
            l.LessonId == lessonId);
            if (lesson == null)
            {
                return Ok(new
                {
                    status = "0",
                    message = "Lesson Not Found",
                });
            }
            else
            {
                db.Lessons.Remove(lesson);
                db.SaveChanges();
                return Ok(new
                {
                    status = "1",
                    message = "Lesson deleted successfully",
                });

            }

        }


        [HttpPost]
        public IHttpActionResult editLesson(
            int lessonId,
            AddLessonRequest req)

        {
            try
            {
                var lesson = db.Lessons.FirstOrDefault(
                    l => l.LessonId == lessonId
                );

                if (lesson == null)
                {
                    return Ok(new
                    {
                        status = "0",
                        message = "Lesson not found."
                    });
                }

                lesson.LessonTitle = req.title;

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
                        req.content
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

                return Ok(new
                {
                    status = "1",
                    message = "Lesson updated successfully."
                });
            }
            catch (Exception ex)
            {
                return Ok(new
                {
                    status = "0",
                    message = "Lesson could not be updated: " + ex.Message
                });
            }
        }



        [HttpGet]
        public HttpResponseMessage lessonImage(int lessonImageId)
        {
            var image = db.LessonImages.FirstOrDefault(
                i => i.LessonImageId == lessonImageId
            );

            if (image == null)
                return Request.CreateResponse(HttpStatusCode.NotFound);

            string folderPath =
                HttpContext.Current.Server.MapPath("~/LessonImages");

            string fileName = Path.GetFileName(image.ImageUrl);

            string filePath = Path.Combine(folderPath, fileName);

            if (!File.Exists(filePath))
                return Request.CreateResponse(HttpStatusCode.NotFound);

            string extension = Path.GetExtension(fileName);

            string contentType =
               LessonImageHelper.GetContentType(extension);

            HttpResponseMessage response =
                Request.CreateResponse(HttpStatusCode.OK);

            response.Content = new StreamContent(
                new FileStream(filePath, FileMode.Open, FileAccess.Read)
            );

            response.Content.Headers.ContentType =
                new MediaTypeHeaderValue(contentType);

            return response;
        }
    }
}

using LessonMakerApi.Models;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Web.Http;

namespace LessonMakerApi.Controllers.authFlow
{
    
    
    public class AuthFlowController : ApiController
    {
        LessonMakerEntities db = new LessonMakerEntities();

        [HttpGet]
        public IHttpActionResult dataCellLogin(string email, string password)
        {
            var user = db.DataCells.FirstOrDefault(u =>
            u.Email == email && u.Password == password);

            if (user == null)
            {
                return Ok(
                    new
                    {
                        status = "0",
                        message = "Invalid username or password"
                    });
            }
            return Ok(
                new
                {
                    status = "1",
                    message = "Login Successfully"
                });

        }

        [HttpGet]
        public IHttpActionResult Login(string email, string password, string role)
        {
            if (role == "Student")
            {
              
                var student = db.Students.FirstOrDefault(s =>
                    s.Password == password && (s.Email == email || s.AridNo == email));

                if (student == null)
                {
                    return Ok(new
                    {
                        status = "0",
                        message = "Invalid username or password",
                        type = "Student"

                    });
                }
                else
                {
                    return Ok(new
                    {
                        status = "1",
                        message = "Login Successfully",
                        type = "Student",
                        data = new
                        {
                            id = student.StudentId,
                            aridNo = student.AridNo,
                            name = student.StudentName,
                            email = student.Email
                        }

                    });

                }

            }
            else
            {

                var teacher = db.Teachers.FirstOrDefault(s =>
            s.Email == email && s.Password == password);

                if (teacher == null)
                {
                    return Ok(new
                    {
                        status = "0",
                        message = "Invalid username or password",
                        type = "Teacher"

                    });
                }
                else
                {
                    return Ok(new
                    {
                        status = "1",
                        message = "Login Successfully",
                        type = "Teacher",
                        data = new
                        {
                            id = teacher.TeacherId,
                            name = teacher.TeacherName,
                            email = teacher.Email
                        }
                    });

                }

            }


        }
       
    }
}
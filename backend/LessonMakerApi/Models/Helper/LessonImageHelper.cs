using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text.RegularExpressions;
using System.Web;

namespace LessonMakerApi.Models.Helper
{
    public class LessonImageHelper
    {
        public static string SaveImages(
      string html,
      int lessonId,
      LessonMakerEntities db)
        {
            if (string.IsNullOrEmpty(html))
                return html;

            string folderPath =
                HttpContext.Current.Server.MapPath("~/LessonImages");

            Directory.CreateDirectory(folderPath);

            // Find every image tag in HTML
            html = Regex.Replace(
                html,
                @"<img\b[^>]*>",
                imgMatch =>
                {
                    string imgTag = imgMatch.Value;

                    // Find image src
                    Match srcMatch = Regex.Match(
                        imgTag,
                        @"\bsrc\s*=\s*(['""])(.*?)\1",
                        RegexOptions.IgnoreCase | RegexOptions.Singleline
                    );

                    if (!srcMatch.Success)
                        return imgTag;

                    string imageData = HttpUtility.HtmlDecode(
                        srcMatch.Groups[2].Value
                    );

                    // Existing URL: keep it unchanged
                    if (!imageData.StartsWith(
                        "data:image/",
                        StringComparison.OrdinalIgnoreCase))
                    {
                        return imgTag;
                    }

                    // Read Base64 image
                    Match base64Match = Regex.Match(
                        imageData,
                        @"^data:image/(png|jpg|jpeg|gif|webp|bmp);base64,(.*)$",
                        RegexOptions.IgnoreCase | RegexOptions.Singleline
                    );

                    if (!base64Match.Success)
                        throw new Exception("Unsupported image format.");

                    string extension =
                        base64Match.Groups[1].Value.ToLower();

                    if (extension == "jpeg")
                        extension = "jpg";

                    byte[] imageBytes = Convert.FromBase64String(
                        base64Match.Groups[2].Value
                    );

                    // Create unique filename
                    string fileName =
                        Guid.NewGuid().ToString("N") + "." + extension;

                    string filePath = Path.Combine(
                        folderPath,
                        fileName
                    );

                    // Save image in root LessonImages folder
                    File.WriteAllBytes(filePath, imageBytes);

                    // Save image record in database
                    LessonImage image = new LessonImage();

                    image.LessonId = lessonId;
                    image.ImageUrl = fileName;
                    image.CreatedAt = DateTime.UtcNow;

                    db.LessonImages.Add(image);
                    db.SaveChanges();

                    // Replace Base64 with API URL
                    string imageUrl =
                        "/api/Teacher/lessonImage?lessonImageId="
                        + image.LessonImageId;

                    return imgTag.Replace(
                        srcMatch.Value,
                        "src=\"" + imageUrl + "\""
                    );
                },
                RegexOptions.IgnoreCase | RegexOptions.Singleline
            );

            return html;
        }


        public static string GetContentType(string extension)
        {
            extension = extension.ToLower();

            if (extension == ".png")
                return "image/png";

            if (extension == ".jpg" || extension == ".jpeg")
                return "image/jpeg";

            if (extension == ".gif")
                return "image/gif";

            if (extension == ".webp")
                return "image/webp";

            if (extension == ".bmp")
                return "image/bmp";

            return "application/octet-stream";
        }


        public static string CopyImages(
            int originalLessonId,
            int copiedLessonId,
            string content,
            LessonMakerEntities db)
        {
            var originalImages = db.LessonImages
                .Where(i => i.LessonId == originalLessonId)
                .ToList();

            string folderPath =
                HttpContext.Current.Server.MapPath("~/LessonImages");

            Directory.CreateDirectory(folderPath);

            foreach (var originalImage in originalImages)
            {
                string oldFileName = Path.GetFileName(
                    originalImage.ImageUrl
                );

                string oldFilePath = Path.Combine(
                    folderPath,
                    oldFileName
                );

                if (!File.Exists(oldFilePath))
                    continue;

                // Create a new physical file for the student
                string extension = Path.GetExtension(oldFileName);

                string newFileName =
                    Guid.NewGuid().ToString("N") + extension;

                string newFilePath = Path.Combine(
                    folderPath,
                    newFileName
                );

                File.Copy(oldFilePath, newFilePath);

                // Create a new database record
                LessonImage newImage = new LessonImage();

                newImage.LessonId = copiedLessonId;
                newImage.ImageUrl = newFileName;
                newImage.CreatedAt = DateTime.UtcNow;

                db.LessonImages.Add(newImage);
                db.SaveChanges();

                // Replace original image ID with new image ID
                string oldUrl =
                    "/api/Teacher/lessonImage?lessonImageId="
                    + originalImage.LessonImageId;

                string newUrl =
                    "/api/Teacher/lessonImage?lessonImageId="
                    + newImage.LessonImageId;

                content = content.Replace(oldUrl, newUrl);
            }

            return content;
        }
    }
}
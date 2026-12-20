using System;
using System.Collections.Generic;
using System.Linq;
using System.Text.RegularExpressions;
using System.Web;

namespace LessonMakerApi.Models.Helper
{
    public class Create_LessonContentHelper
    {
        public static string SaveHeadings(
     string html,
     int lessonId,
     LessonMakerEntities db)
        {
            int sortOrder = 1;

            int h1Count = 0;
            int h2Count = 0;
            int h3Count = 0;

            html = Regex.Replace(
                html,
                @"<h([1-3])\b([^>]*)>(.*?)</h[1-3]\s*>",
                match =>
                {
                    int level = Convert.ToInt32(match.Groups[1].Value);

                    string attributes = match.Groups[2].Value;
                    string headingContent = match.Groups[3].Value;

                    // Get heading text
                    string headingTitle = Regex.Replace(
                        headingContent,
                        "<.*?>",
                        ""
                    );

                    headingTitle = HttpUtility.HtmlDecode(headingTitle).Trim();

                    if (string.IsNullOrWhiteSpace(headingTitle))
                        return match.Value;

                    // Generate MS Word style numbering
                    string headingNumber = "";

                    if (level == 1)
                    {
                        h1Count++;
                        h2Count = 0;
                        h3Count = 0;

                        headingNumber = h1Count.ToString();
                    }
                    else if (level == 2)
                    {
                        if (h1Count == 0)
                            h1Count = 1;

                        h2Count++;
                        h3Count = 0;

                        headingNumber = h1Count + "." + h2Count;
                    }
                    else if (level == 3)
                    {
                        if (h1Count == 0)
                            h1Count = 1;

                        if (h2Count == 0)
                            h2Count = 1;

                        h3Count++;

                        headingNumber = h1Count + "." +
                                        h2Count + "." +
                                        h3Count;
                    }

                    // Get existing heading ID
                    Match idMatch = Regex.Match(
                        attributes,
                        @"\bid\s*=\s*(['""])(.*?)\1",
                        RegexOptions.IgnoreCase
                    );

                    string headingId;

                    if (idMatch.Success)
                    {
                        headingId = idMatch.Groups[2].Value;
                    }
                    else
                    {
                        headingId = "heading-" + sortOrder;

                        attributes += " id=\"" + headingId + "\"";
                    }

                    // Save Table of Content
                    TableOfContent toc = new TableOfContent();

                    toc.LessonId = lessonId;
                    toc.HeadingTitle = headingNumber + " " + headingTitle;
                    toc.HeadingLevel = level;
                    toc.HeadingId = headingId;
                    toc.SortOrder = sortOrder;

                    db.TableOfContents.Add(toc);

                    // Save Keyword
                    LessonKeyword keyword = new LessonKeyword( );

                    keyword.LessonId = lessonId;
                    keyword.Keyword = headingTitle;

                    db.LessonKeywords.Add(keyword);

                    sortOrder++;

                    return "<h" + level + attributes + ">" +
                           headingContent +
                           "</h" + level + ">";
                },
                RegexOptions.IgnoreCase | RegexOptions.Singleline
            );

            return html;
        }

        public class AddLessonRequest
        {
            public string title { get; set; }
            public string content { get; set; }
        }
    }
}
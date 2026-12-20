//
//  AllowAccessView.swift
//  LessonMaker
//
//  Layer 3: UI – teacher: choose a course, choose a student, give access.
//

import SwiftUI

struct AllowAccessView: View {
    @EnvironmentObject var auth: AuthService
    @EnvironmentObject var courseService: TeacherMyCoursesService
    @EnvironmentObject var accessService: AccessService
    @Environment(\.dismiss) private var dismiss

    @State private var selectedCourse: TeacherMyCourse? = nil
    @State private var selectedStudentId: Int? = nil
    @State private var retry = 0
    @State private var busy = false
    @State private var showDone = false
    @State private var doneName = ""

    // the button works only when a course AND a student are selected
    var canAllow: Bool {
        guard let id = selectedStudentId, selectedCourse != nil, !busy else { return false }
        return accessService.availableStudents.contains { $0.studentId == id }
    }

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(title: "Allow Access", showBack: true)

            ScrollView {
                VStack(spacing: 12) {
                    courseDropdown

                    if courseService.isLoading {
                        ProgressView()
                    } else if !courseService.errorMessage.isEmpty {
                        Text(courseService.errorMessage)
                    } else if accessService.loadingStudents {
                        ProgressView("Loading students...")
                    } else if let warning = accessService.studentListError {
                        Text(warning)
                        Button("Try Again") {
                            selectedStudentId = nil
                            retry += 1
                        }
                    } else if selectedCourse != nil && accessService.availableStudents.isEmpty {
                        Text("No students available.")
                            .font(.system(size: 14))
                            .foregroundStyle(Color.lmMuted)
                            .padding(.top, 40)
                    }

                    ForEach(accessService.availableStudents) { student in
                        let isSelected = (selectedStudentId == student.studentId)

                        Button {
                            selectedStudentId = student.studentId
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(student.studentName)
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(isSelected ? Color.white : Color.lmNavy)
                                Text(student.aridNo ?? "")
                                    .font(.system(size: 12))
                                    .foregroundStyle(isSelected ? Color.white.opacity(0.85) : Color.lmMuted)
                            }
                            .padding(16)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(isSelected ? Color.lmBlue : Color.white)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(isSelected ? Color.clear : Color.lmFieldBorder, lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 20)
            }

            BottomButton(title: "Allow Access", isEnabled: canAllow, action: allow)
        }
        .background(Color.lmBackground)
        .toolbar(.hidden, for: .navigationBar)
        .task {
            await courseService.loadTeacher(teacherId: auth.userId)
        }
        .disabled(busy)
        .task(id: "\(auth.userId):\(selectedCourse?.id ?? 0):\(retry)") {
            await accessService.loadAvailableStudents(teacherId: auth.userId, courseId: selectedCourse?.courseId)
        }
        .alert("Access Granted", isPresented: $showDone) {
            Button("OK") {
                dismiss()
            }
        } message: {
            Text("\(doneName) can now edit copies and submit them for review.")
        }
    }

    // The box where the teacher picks a course
    var courseDropdown: some View {
        Menu {
            ForEach(courseService.myCourses) { course in
                Button("\(course.courseCode ?? "") · \(course.courseName ?? "")") {
                    guard course.id > 0 else { return }
                    selectedCourse = course
                    selectedStudentId = nil
                }
            }
        } label: {
            HStack {
                if let course = selectedCourse {
                    Text("\(course.courseCode ?? "") · \(course.courseName ?? "")")
                        .foregroundStyle(Color.lmNavy)
                } else {
                    Text("Select the course you want to give access")
                        .foregroundStyle(Color.lmPlaceholder)
                }

                Spacer()

                Image(systemName: "chevron.down")
                    .font(.system(size: 12))
                    .foregroundStyle(Color.lmMuted)
            }
            .font(.system(size: 14))
            .padding(.horizontal, 14)
            .frame(height: 48)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.lmFieldBorder, lineWidth: 1)
            )
        }
    }

    func allow() {
        guard canAllow, let course = selectedCourse, let studentId = selectedStudentId else {
            return
        }
        let studentName = accessService.availableStudents.first { $0.id == studentId }?.studentName ?? ""

        busy = true
        Task {
            defer { busy = false }
            let worked = await accessService.allow(studentId: studentId, courseId: course.id, teacherId: auth.userId)
            if worked {
                doneName = studentName
                showDone = true
            }
        }
    }
}

#Preview {
    NavigationStack {
        AllowAccessView()
    }
    .withPreviewServices()
}

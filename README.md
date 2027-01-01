# Todyapp - Full-Stack Swift To-Do Application 🚀

This is an example project made to learn end-to-end development with Swift; it is not a live service.

Hello! This is **Todyapp**, a complete task management system I built using **Swift** for both Backend and Frontend. 

| Login | Task list | New task | Dark mode |
| :---: | :---: | :---: | :---: |
| <img src="docs/screenshots/login.png" alt="Login screen with email and password fields" width="180"> | <img src="docs/screenshots/task-list.png" alt="Task list for today with four tasks, one of them completed" width="180"> | <img src="docs/screenshots/new-task.png" alt="New task form with a title, a description, and start and end dates" width="180"> | <img src="docs/screenshots/task-list-dark.png" alt="The same task list in dark mode" width="180"> |

**Design inspiration:** https://www.figma.com/design/UJUFP9MIpkmXmRVXV9ixlB/Todyapp---Todo-list-mobile-app--Community-?node-id=582-5288&t=QJwbU66X3F1yhRxD-0

### 🛠 Technologies Used

**Backend (Vapor Framework):**
- Written in **Swift 6**.
- **PostgreSQL** database with Fluent ORM.
- **JWT (JSON Web Token)** for secure user authentication.
- **Bcrypt** for password hashing.
- **Eager Loading** for relational data management.

**Mobile (SwiftUI):**
- **MVVM** architecture.
- **async/await** for modern networking.
- **KeychainAccess** for secure token storage.
- **NavigationStack** with a centralized **Route** system.
- **Custom UI Components** and Splash Screen.

### 🌟 Key Features
- **Secure Auth:** Users can register and login with encrypted passwords.
- **CRUD Operations:** Create, Read, Update, and Delete tasks directly linked to your account.
- **User Sync:** Every task is assigned to a specific user via database relationships.
- **Modern UX:** Smooth transitions, adaptive UI, and onboarding screens.

### 📁 Project Structure
- `todo/` – Backend API (Vapor, Fluent, PostgreSQL).
- `todoAppSwiftUI/` – iOS app (SwiftUI).

### 🔑 Environment Variables
The backend reads these variables. Never commit their values.

| Name | Required |
| --- | --- |
| `JWT_SECRET` | Yes. The app stops with an error if it is missing or empty. |
| `DATABASE_HOST` | Set it to match your PostgreSQL setup. |
| `DATABASE_PORT` | No. The standard PostgreSQL port is used if it is not set. |
| `DATABASE_USERNAME` | Set it to match your PostgreSQL setup. |
| `DATABASE_PASSWORD` | Set it to match your PostgreSQL setup. |
| `DATABASE_NAME` | Set it to match your PostgreSQL setup. |

For local development, put them in a file named `.env` inside the `todo/` folder, one `NAME=value` per line. Git ignores this file.

### ▶️ Running the Backend
You need a Swift 6 toolchain and a running PostgreSQL database.

```bash
cd todo
swift build
swift run todo migrate
swift run todo serve
```

`migrate` creates the database tables. Run the commands from the `todo/` folder so that the `.env` file is found.

> `todo/docker-compose.yml` passes `JWT_SECRET` to the containers. Every `docker compose` command that reads this file, including `up db`, stops with an error if `JWT_SECRET` is missing or empty.

The tests need no database and no environment variables. Run them from the `todo/` folder with `swift test`.

### 📱 Running the iOS App
1. Open `todoAppSwiftUI/todoAppSwiftUI.xcodeproj` in Xcode. The deployment target is iOS 26.2.
2. In `todoAppSwiftUI/todoAppSwiftUI/Constants/Constants.swift`, replace the `baseURL` placeholder with the address of your running backend.
3. Build and run the app.

### ⚠️ Known Limitations
- The server does not check password length; only the app does.
- There is no limit on login attempts.
- The daily list shows only the first 10 tasks.
- The register screen can show technical error messages.
- If the server can't be reached when the app starts, the user is signed out.

---
Built with passion by **Kerem Saltık**.


# Invisassistant

<p align="center">
  <img src="Invisassistant/Assets.xcassets/AppIcon.appiconset/appIcon.png" width="120" alt="Invisassistant app icon"/>
</p>

<p align="center">
  <img width="18%" height="18%" alt="home" src="https://github.com/user-attachments/assets/8523b7be-8b9b-42df-9799-08d2b6bfaa80" />
  <img width="18%" height="18%" alt="calendar" src="https://github.com/user-attachments/assets/3d7f72e4-3b10-4fc4-8ccf-b77f75938a71" />
  <img width="18%" height="18%" alt="widget" src="https://github.com/user-attachments/assets/a9576f93-2e67-45b3-892b-762459741aea" />
</p>

## Description

Invisassistant is an iOS companion app for people undergoing clear aligner (invisible braces) treatment. It tracks how long you wear your aligners each day, reminds you before you fall short of your daily goal, and keeps your aligner change schedule and dental appointments organized — all with a one-tap interactive home screen widget.

<br />

## Features

### ◆ Home(主頁）
#### Set Your Wearing Infomation and Never Miss Your Daily Wear Goal
<img width="250" alt="setting" src="https://github.com/user-attachments/assets/83d8d1c6-8e41-4bc0-b88f-2157fa378a59" />

#### Track Your Daily Wear Time at a Glance
- Tap "牙套拿下來了" when you take your aligners out and "牙套帶回去了" when you put them back — Invisassistant handles the rest. 
- The dashboard shows live donut charts of today's worn and not-worn time, updating every second while your aligners are out.

#### Log Without Opening the App
- An interactive home screen widget (WidgetKit + App Intents) shows a live countdown of your remaining not-worn quota and lets you record time with a single tap. 
- Data stays in sync with the app through an App Group and a shared SwiftData container.

<img width="250" alt="widget" src="https://github.com/user-attachments/assets/9db96507-78e9-4040-990d-279e7fd9f9c5" />
<img width="250" alt="buttonTap" src="https://github.com/user-attachments/assets/066d3e4d-8bc2-4d99-a163-43d11e847abd" />

### Review Progress with Per-Aligner Charts
Each aligner gets its own bar chart built with Swift Charts, showing worn hours for every day of that aligner's duration, so you can review your compliance across the whole treatment.

<img width="250" alt="chart" src="https://github.com/user-attachments/assets/cabb6143-c7f3-4231-9592-0947bb451a1b" />

#### ! Never Miss Your Daily Wear Goal
Set your minimum daily wear hours, and the app calculates how much "aligner-free" time you have left today. When only 30 minutes of your daily quota remain, a local notification reminds you to put your aligners back in.

---
### ◆ Calendar(日曆）
#### Plan Your Treatment on the Calendar
- Enter how many days you'll wear each aligner, and the calendar automatically marks every aligner change date. 
- You can also add, edit, and remove dental appointments directly on the calendar.

<img width="250" alt="calendarPlan" src="https://github.com/user-attachments/assets/2003889e-4da4-4b23-a7e3-44327db0c3ca" />

**Requirements:** iOS 18.0+

<br />

## Technical Approach

### Architecture
- MVVM design pattern
- Combine for reactive state updates and timer-driven UI refresh

### iOS Frameworks
- SwiftUI
- SwiftData (persistence shared between app and widget)
- Swift Charts
- WidgetKit with interactive App Intents
- UserNotifications
- App Groups for app–widget data sharing

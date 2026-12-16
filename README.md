MindCare – Mental Wellness

MindCare is a Flutter-based mental wellness application designed to help users explore mental wellness assessments, connect with counsellors, and manage counselling appointments.

Features

1. Authentication and User Management

User registration and login using Firebase Authentication.

User profile information stored in Cloud Firestore.

Role-based navigation after login.

Three user roles:

Client: Accesses the main application and wellness features.

Counsellor: Accesses the counsellor dashboard.

Admin: Accesses the administration dashboard.


Counsellor accounts require administrator approval before accessing counsellor features.


2. Mental Wellness Assessments

The application includes assessment screens for:

Clinical Depression

PTSD

Bipolar Disorder

Anxiety (Coming Soon)


These assessments are intended to support awareness and self-reflection. They are not a substitute for professional diagnosis or clinical evaluation.

3. Appointment Booking

Clients can request appointments with approved counsellors.

Current booking functionality includes:

Displaying approved counsellors.

Selecting a preferred counsellor.

Choosing an appointment date.

Selecting an available time slot.

Saving appointment requests with a Pending status.

Viewing booked appointments.


4. Counsellor Dashboard

The counsellor dashboard provides:

Counsellor profile verification.

Account approval status.

Appointment overview and statistics.

Display of assigned client appointments.

Appointment status management.


Available appointment statuses:

Pending

Confirmed

Cancelled

Completed


5. Admin Dashboard

The application includes an Admin dashboard entry point through role-based navigation. Administrative functionality can be used for managing users, reviewing counsellor approvals, and overseeing appointments as those modules are implemented.

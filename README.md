# EscapeYourDreamsDB
A relational database design and SQL artifact set created for the **Escape Your Dreams** business scenario, focused on structured entity modeling, data integrity, and operational queries.

## Overview
**Domain:** Implementing business operations database and record tracking for Escape Your Dreams

- **1. Catalog & Challenges**
Dream Rooms (Dream_Rooms): The escape-room experiences—themes, difficulty levels, time limits, max team size, base pricing, failure "punishment" descriptions, and active status.
Puzzles (Puzzles): Individual challenges inside each room (ciphers, logic, audio, mechanical, etc.), ordered by sequence with average solve times and hint availability.

- **2. Users & Groups**
Customers (Customers): Player profiles (names, contact info, city, signup timestamp).
Teams (Teams): Named player groups with a designated captain (captain_customer_id) and team size.
Team Members (Team_Members): Junction/membership entity linking customers to teams with roles (e.g., Captain, Player) and join dates.

- **3. Operations & Scheduling**
Employees (Employees): Staff records (Managers, Front Desk, Game Masters), hire dates, and active status.
Bookings (Bookings): Scheduled room reservations tying together a room, team, booking employee, start/end times, status, and total amount.
Payments (Payments): Financial transactions tied to bookings (payment method, amount paid, status—Completed, Refunded, Deposit—and timestamp).

- **4. Gameplay, Outcomes & Analytics**
Game Sessions (Game_Sessions): Actual playthrough records for a booking (1:1 via unique booking_id), including assigned Game Master, actual start/end times, completion duration, hints used, escape outcome, and punishment flag.
Puzzle Attempts (Puzzle_Attempts): Per-puzzle performance within a session (solved status, duration, hints used on that specific puzzle).
Reviews (Reviews): Post-session customer feedback (1–5 rating and comment) tied to both a session and a customer.
Room Win-Rate Alerts (Room_Winrate_Alerts): Automated/logged difficulty flags (populated by the trg_check_room_win_rate_insert trigger and historical inserts) when a room’s win rate drops below 10%, tracking calculated rate, games evaluated, recommended actions, and resolution status.

**Scope:** Academic database design project; main goal is to showcase students’ ability to plan out schema.

## Key Artifacts
- Schema & automation script (.sql) — Defines EscapeYourDreamsDB, all 12 tables (Dream_Rooms, Puzzles, Customers, Teams, Team_Members, Employees, Bookings, Payments, Game_Sessions, Puzzle_Attempts, Reviews, Room_WinRate_Alerts), foreign/unique/check constraints, reporting indexes, the trg_check_room_win_rate_insert trigger, and the GetRoomBookings stored procedure
- Seed data (embedded in script) — Sample inserts for rooms, puzzles, customers, teams, team members, employees, bookings, payments, game sessions, puzzle attempts, reviews, and historical win-rate alerts
- Scenario & reporting queries (embedded in script) — SELECT queries for top-priced rooms, easy rooms, game masters, failed sessions, upcoming bookings, and 5-star reviews
- ERD diagram - https://viewer.diagrams.net/?tags=%7B%7D&lightbox=1&viewer-ui=classic&highlight=0000ff&edit=_blank&layers=1&nav=1&title=EscapeYourDreamDB%20ERD%20Diagram&dark=auto#Uhttps%3A%2F%2Fdrive.google.com%2Fuc%3Fid%3D1ECfRFaJPE3QhYBJ6yRCbnK9wf0670zK2%26export%3Ddownload

## Tech Stack
- **Database:** MySQL
- **Modeling:** ERD & relational normalization design

## Design Highlights
- **Normalization & Keys:** Separated core entities to reduce duplication and enforce referential integrity.
- **Querying:** Built queries to answer common business questions (e.g., availability, customer history, revenue summaries).
- **Tradeoffs:** Denormalization (reporting/audit convenience): Stored total_amount on Bookings and team_size on Teams (plus logged calculated_win_rate and total_games_evaluated inside Room_WinRate_Alerts) for faster reads and historical auditability, trading off the risk of drift if payments, rosters, or past sessions change.

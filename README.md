# EscapeYourDreamsDB

A relational database design and SQL artifact set for the **Escape Your Dreams** business scenario, focused on structured entity modeling, data integrity, automation, and operational queries.

## Overview

- **Domain:** Business operations and record tracking for Escape Your Dreams.
- **Scope:** Academic database design project demonstrating relational schema planning, integrity constraints, trigger-based alerting, and reporting queries.
- **Entities (12 tables across 4 domains):**
  - **1. Catalog & Challenges**
    - `Dream_Rooms`: Escape-room experiences—themes, difficulty levels, time limits, max team size, base pricing, failure "punishment" descriptions, and active status.
    - `Puzzles`: Challenges inside each room (ciphers, logic, audio, mechanical, etc.), ordered by sequence with average solve times and hint availability.
  - **2. Users & Groups**
    - `Customers`: Player profiles (names, contact info, city, signup timestamp).
    - `Teams`: Named player groups with a designated captain (`captain_customer_id`) and team size.
    - `Team_Members`: Junction table linking customers to teams with roles (e.g., Captain, Player) and join dates.
  - **3. Operations & Scheduling**
    - `Employees`: Staff records (Managers, Front Desk, Game Masters), hire dates, and active status.
    - `Bookings`: Scheduled reservations linking room, team, booking employee, start/end times, status, and total amount.
    - `Payments`: Transactions tied to bookings (payment method, amount paid, status—Completed, Refunded, Deposit—and timestamp).
  - **4. Gameplay, Outcomes & Analytics**
    - `Game_Sessions`: Actual playthrough records (1:1 with bookings via unique `booking_id`), assigned Game Master, start/end times, completion duration, hints used, escape outcome, and punishment flag.
    - `Puzzle_Attempts`: Per-puzzle performance within a session (solved status, duration, hints used).
    - `Reviews`: Post-session ratings (1–5) and comments tied to a session and customer.
    - `Room_WinRate_Alerts`: Low-win-rate (<10%) flags logged by `trg_check_room_win_rate_insert` and historical inserts, including calculated rate, games evaluated, recommended actions, and resolution status.

## Key Artifacts

- **SQL script (`EscapeYourDreamsDB.sql`):** Creates the database, all 12 tables, foreign/unique/check constraints, reporting indexes, the `trg_check_room_win_rate_insert` trigger, and the `GetRoomBookings` stored procedure.
- **Embedded seed & query blocks:** Sample inserts across all domains plus `SELECT` queries for top-priced rooms, easy rooms, game masters, failed sessions, upcoming bookings, and 5-star reviews.
- **ERD diagram:** <img width="4372" height="2282" alt="EscapeYourDreamDB ERD Diagram drawio" src="https://github.com/user-attachments/assets/d618632a-4af1-4f82-ab32-5c2603f69a0f" />


## Tech Stack

- **Database:** MySQL
- **Modeling:** ERD & relational normalization design

## Design Highlights

- **Normalization & Keys:** Separated core entities to reduce duplication and enforce referential integrity.
- **Querying & Automation:** Includes scenario-based `SELECT` queries, a parameterized `GetRoomBookings` procedure, and an `AFTER INSERT` trigger to flag rooms below a 10% win rate.
- **Tradeoffs:** Stored `total_amount` on `Bookings` and `team_size` on `Teams` (and logged `calculated_win_rate` and `total_games_evaluated` in `Room_WinRate_Alerts`) for faster reads and auditability, accepting the risk of drift if rosters, payments, or historical sessions change.

# Seminar Management Module

An AL extension for Microsoft Dynamics 365 Business Central that manages the full
seminar lifecycle — seminars, instructors, rooms and participant registrations —
and exports registration data to XML.

## Overview

The module lets you maintain a catalogue of seminars, the instructors who teach
them and the rooms where they are held, then record participant registrations
against each seminar. A registration moves through a status workflow
(`Planning → Registration → Finished → Cancelled`) with validation rules that
keep the data consistent, and each registration can be exported to an XML file.

## Features

- **Seminar catalogue** — code, name, duration, price, minimum/maximum
  participants, with a search name kept in sync automatically.
- **Instructors** — classified as *Worker* or *Subcontractor*.
- **Seminar rooms** — full address details and participant capacity.
- **Registrations** — header/line structure; selecting a seminar copies its
  defaults (name, duration, price, participant limits), and choosing a room warns
  when its capacity is below the registration's maximum participants.
- **Business rules** — the starting date and seminar can only be changed while the
  registration is in *Planning*; registrations can only be deleted in *Planning* or
  *Cancelled*; a price change can cascade to all unregistered lines; renaming is
  blocked.
- **XML export** — export a participant list (seminar header plus participants,
  including looked-up customer names) via a request page.
- **Role Center** — a dedicated home page linking the module's lists.

## Objects

| Type | ID | Name |
|---|---|---|
| Table | 50010 | Seminar |
| Table | 50020 | Instructor |
| Table | 50030 | Seminar Room |
| Table | 50040 | Seminar Registration Header |
| Table | 50050 | Seminar Registration Line |
| Table Extension | 50000 | Sales & Receivables Setup Ext (adds *G/L Account No.*) |
| Page | 50010 | Seminar Card |
| Page | 50011 | Seminar List |
| Page | 50012 | Instructor List |
| Page | 50013 | Seminar Room Card |
| Page | 50014 | Seminar Room List |
| Page | 50015 | Seminar Registration Card |
| Page | 50016 | Seminar Registration Subpage |
| Page | 50017 | Role Center |
| Page | 50018 | Seminar Registration List |
| XMLport | 50010 | Seminar Registration Export |

## Prerequisites

- Microsoft Dynamics 365 Business Central (application `19.0`, runtime `8.0`, on-prem target)
- Dependency: **Polish Functionality – Starter Pack** (IT.integro sp. z o.o.)
- Visual Studio Code with the **AL Language** extension

## Getting started

1. Clone the repository and open the folder in VS Code.
2. Create `.vscode/launch.json` with your Business Central server and instance
   (this file is intentionally not committed).
3. Run **AL: Download Symbols** to fetch the base and dependency symbols into
   `.alpackages/`.
4. Press `Ctrl+F5` to compile and publish the extension.
5. From the Business Central search, open **Seminar List** to begin, or set the
   **Role Center** profile as your home page.

## Project structure

```
tables/            Seminar, Instructor, Seminar Room, Registration Header/Line
tableextensions/   Sales & Receivables Setup extension
pages/             Cards, lists, subpage and Role Center
XMLports/          Seminar Registration Export
Translations/      Polish translation (grupa923.pl.xlf)
```

## License

For educational use.

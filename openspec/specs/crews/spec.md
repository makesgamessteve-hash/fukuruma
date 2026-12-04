# crews Specification

## Purpose

Puts people aboard the dolls: a unique bridge crew on every doll, each officer with a face, a name, one bonus and a
short story thread, and crews who work, eat and sleep aboard on a daily plan. A living ship with light roles: no
hiring, no morale, no losses.

## Requirements

### Requirement: Every doll has a crew
Every doll but the Exosuit and Harbour SHALL have a crew, and a doll recalled and sent out again SHALL have the
same crew. Its bridge officers SHALL each have a name, a face, a role, a bonus and
a story thread of their own. Rosters SHALL be part of the simulation, made from the world seed when their doll
first exists and kept in saved games. The first doll of each kind SHALL have its
officers written by hand.

#### Scenario: The bridge crew
- **WHEN** the Commander walks onto the Jump Ship's bridge
- **THEN** its officers on watch sit at their stations, each a different person with their own face and name

#### Scenario: Sent out again
- **WHEN** the Commander recalls a Drop Ship into its hold and deploys it again
- **THEN** its officers are the same people

#### Scenario: A new station
- **WHEN** a Space Station is deployed at a new world
- **THEN** it has eight officers of its own, the same every time for the same game

### Requirement: Officers help and talk
Each officer SHALL give their bonus while their doll has its crew. The use command at an officer SHALL open a talk
with a report on their part of the doll, small talk and the next step of their thread. Events the ship AI reports
SHALL be reported by the officer whose job it is when one is aboard, with their portrait.

#### Scenario: A report
- **WHEN** the Commander asks the Jump Ship's chief engineer for a report
- **THEN** the engineer tells the Jump Ship's wear

#### Scenario: Autopilot
- **WHEN** the Drop Ship's autopilot is engaged with its crew aboard
- **THEN** its pilot reports it, with their portrait

### Requirement: Life aboard
Crews SHALL keep watches: officers at their stations on duty, and at messes, cabins and workshops otherwise. Everyone
SHALL follow their own day of work, meals, sleep and pastimes. People SHALL turn to the Commander nearby, and all but
the officers SHALL go to their cabins while boarders are aboard. None of this SHALL change the simulation beyond where officers are.

#### Scenario: Dinner
- **WHEN** the Commander walks into a galley at the evening meal
- **THEN** crew members sit at its tables

### Requirement: Everyone aboard is a person
Every crew member who is not an officer SHALL be a person with a name, a job, a cabin, a mess, a workplace and a day
of their own, generated from the world seed so that they are the same every time, and SHALL only be evaluated where
the Commander can meet them.

#### Scenario: The same person
- **WHEN** the Commander meets a crew member in a corridor, leaves the doll and comes back at the same hour a day later
- **THEN** the same person, with the same name, job and cabin, is where their day puts them

### Requirement: Crew sizes and families
The crews SHALL number Walker 6, Land Explorer 48, Drop Ship 80, Continental Explorer 320, each Space Station 1,500 and
the Jump Ship 12,000, officers included. Families with children SHALL live aboard the Jump Ship and the Space Stations.
No more than the drawing budget of people SHALL be evaluated at once.

#### Scenario: A school morning
- **WHEN** the Commander walks into a school on the Jump Ship in the morning
- **THEN** children sit in it, and no more people are drawn than the budget allows

### Requirement: Living places
Every doll SHALL give its crew cabins and a place to eat, and by its size bars, gyms, sports courts, pools, parks,
schools and markets (design §6b).

#### Scenario: A bar at night
- **WHEN** the Commander walks into a station's bar in the evening
- **THEN** crew members off watch sit and stand in it

### Requirement: Realistic people
People SHALL have realistic human proportions and faces in the lived-in working-crew style, every adult the
Commander's height. Each person's HUD portrait SHALL be rendered from their own head at 48 × 48 pixels.

#### Scenario: A portrait
- **WHEN** an officer reports an event
- **THEN** their 48 × 48 portrait, of the same face as their figure, is shown beside the line

### Requirement: The Crown overlooks the ship
The Jump Ship's bridge SHALL stand at the aft edge of the bow tower's top, 80 m across, with the Commander's seat on a
dais, twelve officer stations round it, the star map before the forward glass and a glass-floored observation
balcony aft from which the length of the ship is in view.

#### Scenario: Looking down the ship
- **WHEN** the Commander stands on the Crown's observation balcony and looks aft
- **THEN** the ship's length, its plates and its jump ring are in view

#### Scenario: The officers at work
- **WHEN** the Commander stands by the seat in the Crown
- **THEN** the officers on watch, most of the twelve at any hour, sit at their desks round the dais, each a person of
  their own

### Requirement: Threads move on by deeds
Each officer's thread SHALL have three steps, each ready once the Commander's deeds reach its count. Each contract
done, each new tier reached by a jump, each stolen doll recovered, each marvel found and each raid turned away SHALL be
one deed.

#### Scenario: A deed
- **WHEN** a stolen doll is recovered
- **THEN** the officers' threads are a deed nearer their next step

### Requirement: Threads end in a choice
The last step of a thread SHALL ask the Commander to choose between two distinct outcomes: the officer's own bonus
raised by half, or another payoff written for that officer (for a generated officer, for their archetype): a second
bonus, credits once, free repairs at the yard once, or a yard discount. The choice SHALL be kept and shown on the
crews' page.

#### Scenario: The closing choice
- **WHEN** the Commander hears an officer's third step and chooses the second outcome
- **THEN** the officer's other payoff applies, their own bonus stays as it was, and the page shows the choice

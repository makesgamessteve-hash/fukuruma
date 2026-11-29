# dangers Specification

## Purpose

What makes a world dangerous at every scale: micro-swarms, snappers and a behemoth on every new world, the weather's bite on foot, and ruins of more than one kind.

## Requirements

### Requirement: Dangers at every scale
Every new world SHALL have micro-swarms that harm a suit near them, beds of snappers that bite within reach, and a
behemoth that tramples whoever is on foot in its way and damages a Walker or Land Explorer in its path.

#### Scenario: A snapper
- **WHEN** the Commander stands within reach of a snapper
- **THEN** the suit's integrity falls every two seconds

#### Scenario: A behemoth and the Walker
- **WHEN** a behemoth reaches the Walker
- **THEN** the Walker is damaged and the trample is felt

### Requirement: Weather that hurts
On foot, a storm SHALL now and then strike lightning near the suit, harming it when close; a sandstorm SHALL load the
filter; snow SHALL drain the power.

#### Scenario: A sandstorm
- **WHEN** the Commander is on foot in a sandstorm
- **THEN** the suit's filter loads

### Requirement: Ruins of more than one kind
A ruin's pylons SHALL show their order either by their marks or by their heights, and the natives' hint SHALL say
which.

#### Scenario: A ruin by heights
- **WHEN** the natives of a world with a ruin by heights are asked about it
- **THEN** they say to wake the pillars from the smallest

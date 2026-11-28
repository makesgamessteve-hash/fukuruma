# story-threads Specification

## Purpose

The mystery arc: threads of steps that wait for the world, speak and act.

## Requirements

### Requirement: Story threads
The game SHALL run story threads made of steps. Each step SHALL wait for its condition, then speak its line and
apply its effect. Finished threads SHALL go into the codex.

#### Scenario: The Signal
- **WHEN** the Commander solves a ruin, jumps to the star the signal points at, and solves that star's ruin
- **THEN** the thread moves through its three steps, rewards exotic matter and is marked answered

### Requirement: The Tyrant
A thread SHALL lead from rumours in a village to a tyrant at the world's stronghold, and a talk with the tyrant SHALL
end it by freeing the natives (when they trust the Commander), paying tribute, or standing against the tyrant behind the
shield.

#### Scenario: Standing firm
- **WHEN** the Commander, shield on, stands against the tyrant
- **THEN** the tyrant backs down, the natives think better of the Commander, and the thread ends

### Requirement: The Wreck and the Seed Vault
A thread SHALL lead from a distress call after a rival visit to a wreck, its log and a cache at another star. Another
SHALL start a seed vault after two species are found and a biotope is harvested, and then make the crops ripen faster.

#### Scenario: The distress call
- **WHEN** a rival ship has visited and the Commander is on foot
- **THEN** a wreck appears on the sensors nearby

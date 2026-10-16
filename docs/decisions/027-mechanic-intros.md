# 027: Each new mechanic opens with a card and a guided first ball

Status: approved, 2026-10-17

## Context
Locked balls (level 16), bombs (26), mystery balls (36) and clock bins (46) appeared without explanation.

## Options considered
1. A card only: drawing, one sentence, "Got it".
2. The card, then the first ball of that kind slows at the prism with a one-line hint.

## Choice
Option 2, chosen by Hrvoje.

## Reason
The card says the rule; the slowed first ball shows it in play, as the level 1 tutorial does.

## Consequences
MechanicIntros picks the mechanic a level brings first. MechanicCard holds the belt until "Got it" and is shown once per mechanic (save id `intro_<kind>`). MechanicGuide slows the first locked ball, bomb or revealed mystery ball to 40% speed; clock levels show their hint for 2.5 s. Colour banners wait until the card closes. Daily levels and autoplay skip intros.

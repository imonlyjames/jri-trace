# JRI — Rita Drive Test Findingshg:\)\.\)\.\)\)\)\)

**Date:** August 19, 2026
**Test type:** First\-use / live drive experience
**Tester:** Rita
**Purpose:** Capture unprompted user reactions and convert them into actionable Designer/Builder work\.

## 1\. Add Stop Flow— State Is Unclear

### Observatione

Rita s RTearched for Kaiser, selected the location she wanted, and saw the checkmark\. RT fc FF

When adding another stop, she became confused because the interface appeared to return to the same **“A”** state\.

### User reaction

> “Add another stop, but it says A again.”

### Problem

The screen does not communicate strongly enough that:

- The previous stop was successfully added\.
- The user is now adding a **new** stop\.
- The current search/select operation is separate from the previous one\.

### Required change

Make the transition between **stop selected → stop added → adding next stop** unmistakable\.

The user should never have to wonder whether the previous selection disappeared or whether they are editing the same stop\.

---

## 2\. Route Summary Was Understandable

### Observation

Rita understood information such as:

- 2 stops
- 15 minutes driving
- 3 stops
- 24 minutes driving

### Finding

The basic route\-summary concept appears understandable without explanation\.

### Recommendation

Preserve the simplicity of this information while the surrounding screens are refined\.

---

## 3\. Unexplained Empty Space

### User reaction

> “There’s that space.”

### Problem

An area of the screen appeared visually empty enough that Rita noticed it without being prompted\.

That means the negative space currently reads more like **missing content** than intentional breathing room\.

### Required change

Designer should review the affected layout and determine whether the space should:

- collapse,
- be redistributed,
- contain relevant route information, or
- become visually intentional through better composition\.

Do not fill it merely for the sake of filling it\.

---

## 4\. Route Polyline Has Poor Visibility

### User reaction

> “I don’t see the lines here. Oh, I do, I do. They’re black.”

### Problem

The route exists, but Rita initially could not find it\.

A route that technically exists but has to be hunted for has failed its primary visual job\.

### Required change

Increase route/polyline visibility against the satellite imagery\.

Review:

- contrast,
- line weight,
- route color,
- outline/halo treatment,
- visibility across light and dark terrain,
- visual priority relative to roads and buildings\.

The route should be immediately identifiable\.

---

# CRITICAL DRIVE\-MODE ISSUES

## 5\. Drive Mode Does Not Look Finished

### User reaction

> “The 3D driving doesn’t look like it’s done at all.”

### Additional reaction

> “The whole bottom of the UI doesn’t look like it’s done.”

### Problem

The Drive experience currently reads as an unfinished implementation rather than the finished JRI driving environment\.

This is broader than individual spacing or styling problems\.

### Required change

Treat **Drive Mode** and its **bottom interface** as a dedicated design/polish pass\.

Do not simply patch individual controls\.

Designer should establish the intended final visual composition, and Builder should reproduce that design without inventing substitute components\.

---

## 6\. Vehicle Arrow Appears to Drive Through Buildings

### User reaction

> “The arrow looks like it’s driving through buildings.”

### Severity

**CRITICAL**

### Problem

The displayed vehicle position does not visually correspond closely enough to the road/route\.

This immediately damages confidence in the driving display\.

### Required behavior

The displayed vehicle position should be reconciled against:

1. actual location,
2. route geometry/polyline,
3. heading,
4. expected road position,
5. confidence in the position data\.

When confidence is sufficient, the displayed vehicle should visually follow the route rather than wandering through nearby structures\.

---

## 7\. Vehicle Arrow Moves Sideways

### User reaction

> “It moves sideways and shit.”

### Severity

**CRITICAL**

### Problem

The arrow can translate in a direction inconsistent with its visual heading\.

The result looks like the vehicle is sliding rather than driving\.

### Required change

Review the relationship between:

- GPS updates,
- heading,
- course,
- arrow rotation,
- position interpolation,
- animation,
- route geometry\.

Movement between position updates should be smoothed appropriately\.

The arrow’s orientation and movement direction need to agree\.

---

## 8\. Route / Polyline Matching

### Discussion

James specifically raised whether the displayed vehicle could be snapped, within reason, to the route polyline\.

### Required investigation

Builder should evaluate route\-aware position matching\.

The displayed location should **not blindly snap** to the route regardless of actual GPS evidence\.

Instead, route matching should be confidence\-aware\.

When the device is clearly traveling along the planned route, JRI can use the route geometry to stabilize the displayed position\.

When evidence indicates that the driver has actually left the route, JRI must allow the vehicle to leave the polyline rather than falsely forcing it back onto the planned route\.

---

## 9\. Vehicle Arrow Is Locked to Screen Center Instead of Geography

### Observation

James manually moved/panned the map\.

The vehicle arrow moved with the screen rather than remaining attached to its actual geographic position\.

### User description

> “The arrow is locked to the center of the map.”

### Severity

**CRITICAL**

### Problem

The arrow appears to be implemented as a center\-screen visual element rather than a geographic vehicle annotation\.

Those are not the same thing\.

The vehicle represents a **real position in the world**\. Its map coordinate should remain stable when the user manipulates the camera\.

---

## 10\. Follow Mode and Free\-Pan Mode Must Be Separate

### Required behavior

**Normal Drive / Follow Mode**

- Vehicle position is geographically anchored\.
- Camera follows the vehicle\.
- Camera may position the vehicle near a preferred screen location\.
- Map orientation/tilt/zoom respond according to the Drive camera design\.

**User Pan / Explore Mode**

When the user manually drags or manipulates the map:

- camera following temporarily disengages,
- vehicle remains attached to its geographic coordinate,
- vehicle is allowed to move away from screen center,
- map movement must not drag the vehicle annotation along with the screen\.

**Return to Follow Mode**

A clear recenter/follow action should restore the normal Drive camera\.

---

# PRIORITY ORDER

## P0 — Must Fix Before Drive Mode Is Considered Ready

1. Vehicle arrow must be geographically anchored rather than screen\-anchored\.
2. Vehicle should no longer visually travel through buildings when route/GPS evidence supports road matching\.
3. Sideways/sliding vehicle movement must be corrected\.
4. Follow\-camera behavior and manual map exploration must be separated\.
5. Route polyline must be immediately visible\.

## P1 — Major Experience Work

6. Finish/redesign the Drive Mode visual treatment\.
7. Finish the bottom Drive interface\.
8. Improve the stop\-addition state transition\.
9. Resolve the visually unexplained empty space\.

## Preserve

10. Keep the simple route\-summary information that Rita understood immediately\.

---

# Core Finding

The route\-building workflow is understandable enough for a new user to progress through it, but **Drive Mode is currently the weak point**\.

The most serious problems are not decorative\.

They concern the relationship between:

**vehicle → road → route → map → camera**

That relationship needs to become believable before cosmetic polish can rescue the experience\. Humans are annoyingly good at noticing when a little arrow violates the laws of geography\.

The goal is simple:

> **When JRI says “this is where you are,” the screen should visually behave as though that statement is true.**
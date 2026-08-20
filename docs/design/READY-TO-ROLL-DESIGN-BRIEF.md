# Just Route It — Redesign the “Ready to Roll” Experience

We are bringing back an earlier Just Route It concept called **Ready to Roll**, but it needs to be completely reinterpreted through the **current JRI design system**.

You already know and have been managing the visual language of this app. **Do not introduce a new design system.** Treat the current JRI UI as authoritative.

The goal is to create what should become one of **Just Route It’s signature experiences**.

## The Product Idea

Just Route It is not trying to beat HERE at being HERE.

HERE provides the underlying deterministic mapping, routing, traffic, truck-routing, and location capabilities.

JRI's differentiation sits **above that deterministic foundation**.

Think of the architecture as:

**Deterministic routing/data → JRI Intelligence → Driver experience**

The intelligence layer receives known facts. It does not invent routing facts. Its job is to interpret, prioritize, and communicate those facts to the driver.

That distinction matters enormously.

The Ready to Roll screen should be the physical manifestation of that intelligence layer.

Think:

> **A pilot's preflight briefing, built for a professional driver.**

Before leaving, the driver should be able to look at one screen and understand:

**“JRI checked my run. Here is what it found.”**

Do **not** present the route as “safe.”

JRI cannot guarantee safety.

Instead, communicate that the route has been **checked, analyzed, or verified against the information available to JRI.**

The interface should create confidence by **showing its work**, not by asking the driver to blindly trust an AI.

---

# The Emotional Moment

Opening Ready to Roll should feel different from opening a navigation app.

The driver has already done the work of entering or importing the run.

Now JRI has done its work.

There should be a distinct psychological transition:

**Planning → Verification → Ready to Roll → Driving**

Ready to Roll is the moment between planning and driving.

It should feel calm.

Confident.

Extremely legible.

Professional.

Almost quiet.

No dashboard clutter.

No giant wall of metrics.

No “AI magic” theatrics.

The intelligence should feel powerful precisely because it has reduced a complicated run into something a driver can understand in seconds.

---

# Primary Driver Questions

The screen needs to answer the questions a professional driver actually cares about before rolling.

### 1. Where am I going?

Show the run and its stops clearly.

The driver should understand the sequence without studying a map.

### 2. When will I get there?

Time is extremely important.

Expose meaningful times prominently:

- Departure
- ETA
- Individual stop arrival times
- Appointment/window times where available
- Expected completion time
- Drive duration
- Meaningful schedule slack or risk

The driver should be able to understand the **temporal shape of the entire day**.

### 3. Will the places be open?

If operating-hours data is available, compare it against predicted arrival.

Examples conceptually:

**OPEN AT ARRIVAL**

**CLOSES 4:00 PM · ETA 3:12 PM**

Or, critically:

**ARRIVAL AFTER CLOSING**

This should be surfaced intelligently rather than buried inside stop details.

### 4. Is this route appropriate for my truck?

Use the deterministic truck-routing information available from the routing layer.

Surface relevant findings such as:

- truck restrictions
- height/weight considerations
- road restrictions
- route warnings
- known access concerns

Again, never imply absolute safety.

Communicate what JRI **checked and found**.

### 5. What requires my attention?

This may be the most important design problem.

Do not make five green checks compete equally with one meaningful warning.

The intelligence layer should establish hierarchy.

If everything looks good, Ready to Roll can feel exceptionally calm.

If one issue deserves attention, that issue should become obvious immediately.

---

# J.R. Intelligence Briefing

Near the top of the experience, I want a concise **J.R. briefing**.

This represents the intelligence layer interpreting the deterministic facts.

Conceptually, something like:

> **Ready to Roll**
>
> I checked your route and stops. Your three stops are reachable within their current operating windows. No truck-route restrictions requiring attention were found. Your route is available offline.

Do **not** use that wording literally unless it fits the actual data and JRI voice.

Design the component so the briefing can adapt.

For example, another run might say:

> I checked your run. Stop 3 closes at 4:00 PM. Your current arrival is 3:18 PM, leaving 42 minutes of margin.

The intelligence should feel like an experienced copilot pointing out what matters.

Not a chatbot giving a paragraph.

---

# Verification System

Explore a compact visual verification language for the major categories JRI checks.

Potential categories include:

**ROUTE**

Truck routing and route viability.

**STOPS**

Destinations and stop sequence.

**TIMING**

Arrival times, appointments, operating windows, and completion.

**ACCESS / RESTRICTIONS**

Relevant truck restrictions or known access concerns.

**OFFLINE**

Whether the information necessary for the run is available if connectivity disappears.

Do not assume these need to become five identical cards.

Design the hierarchy that makes the most sense.

A verified category might use a restrained check or confirmation treatment.

An item requiring attention should immediately break that visual rhythm.

Use color as reinforcement, **not as the only means of communicating state**.

---

# The Run Timeline

I want the driver to be able to understand the whole run.

Explore a compact vertical timeline that feels native to the existing JRI aesthetic.

For example:

**CURRENT LOCATION**

↓

**STOP 1**  
Company / destination  
ETA 9:42 AM  
Open at arrival

↓

**STOP 2**  
Company / destination  
ETA 12:18 PM  
Appointment 12:30 PM

↓

**STOP 3**  
Company / destination  
ETA 3:18 PM  
Closes 4:00 PM

↓

**FINISH**  
Expected completion 4:05 PM

The exact implementation is yours to solve.

It should not become a logistics spreadsheet wearing an iPhone costume.

The driver needs to absorb it quickly.

---

# Primary Action

There should ultimately be one unmistakable action:

**Start Drive**

Once the driver reaches this point, JRI has already performed its briefing.

Do not litter the screen with competing primary actions.

Secondary details can be inspectable when appropriate, but the screen should naturally funnel toward starting the run.

---

# Visual Direction

This must look unmistakably like the **current Just Route It app**.

We are building for modern SwiftUI and want to lean aggressively into Apple's current native capabilities.

In particular, continue using the existing JRI interpretation of **Liquid Glass**.

Use native SwiftUI materials, depth, hierarchy, animation, transitions, typography, symbols, and interaction wherever appropriate.

The interface should feel designed **with Apple's platform**, not like a web dashboard recreated in SwiftUI.

Liquid Glass should provide structure and hierarchy rather than decoration.

Avoid creating a screen full of independent floating glass rectangles simply because glass exists. Humanity has already suffered enough card grids.

Think about:

- layered glass surfaces
- depth and visual hierarchy
- restrained translucency
- native typography
- SF Symbols where appropriate
- smooth state transitions
- subtle motion
- excellent light/dark behavior
- accessibility
- glanceability inside a vehicle
- large, unmistakable status communication
- minimal cognitive load

Preserve the visual DNA of the screens we already built.

---

# Important Product Principle

The interface should **show why JRI believes the driver is ready**.

That is the differentiation.

HERE can calculate the route.

JRI should understand the **run**.

The user shouldn't merely see:

**Route calculated.**

They should understand:

**My route has been checked. My stops have been checked. My timing has been checked. My truck constraints have been considered. JRI has identified what I need to know before I leave.**

That is the product.

---

# Your Assignment

Review the existing JRI screens and components you already have in this project before designing anything.

Then design the new **Ready to Roll** experience so it feels like it has always belonged in this app.

Do not simply resurrect the old Ready to Roll screen.

Use the old concept, but reinterpret it around what JRI has become.

I want you to explore the information architecture, visual hierarchy, Liquid Glass composition, verification states, J.R. briefing, timeline, and Start Drive transition.

The finished screen should make this statement visually without literally writing it:

> **JRI did the thinking before I started driving.**

This should become a recognizable, ownable signature moment for Just Route It.
# Just Route It — Personal Predictive Travel Intelligence

**Status:** Product / Architecture Design  
**Date:** August 20, 2026  
**Working concept:** *HERE knows traffic. JRI learns you.*

---

## 1. Product Thesis

Just Route It should add a user-controlled **Personal Predictive Travel Time** layer on top of HERE's deterministic routing and traffic estimates.

HERE already provides excellent generalized travel-time estimates using live traffic, historical traffic patterns, road restrictions, and route topology.

JRI can add something materially different:

> **A private, on-device model of how this driver actually travels.**

If a user repeatedly drives from the same origin to the same destination, JRI should learn:

- how long the trip usually takes this driver,
- which path the driver actually takes,
- how travel time changes by time of day and day of week,
- where the driver typically loses time,
- how long the driver dwells at recurring locations,
- which of several personally driven route variants performs best,
- whether HERE's current estimate is optimistic or pessimistic relative to this driver's history.

The user should be able to enable or disable this behavior with a clear toggle.

Suggested product label:

> **Use My Travel History**

or

> **Personal Travel Prediction**

This should be opt-in, transparent, local-first, and explainable.

---

## 2. Why This Is Not a Replacement for HERE

HERE Routing API v8 already performs time-aware routing using:

- live traffic,
- historical traffic patterns,
- time-dependent restrictions,
- current or future departure times.

HERE exposes multiple duration concepts:

- `duration`: incorporates available dynamic/historical information,
- `typicalDuration`: typical duration for that time using historical traffic,
- `baseDuration`: free-flow / non-time-aware duration.

JRI should not attempt to recreate this global traffic model.

Instead:

### HERE answers

> “Given the road network and traffic conditions, how long should this route take?”

### JRI answers

> “Given your own history, how long does this trip usually take you?”

Those two answers can coexist.

The strongest implementation is a **fusion model**, not a replacement model.

---

## 3. Core User Experience

A user creates or selects a route.

JRI requests HERE's current route and traffic estimate.

JRI also checks local route history.

Example:

**Brisbane → South San Francisco**

- HERE now: **31 min**
- Your median: **36 min**
- Your last 10 comparable trips: **33–41 min**
- Best personal route: **via Bayshore Blvd**
- Typical dock dwell: **18 min**

JRI could then present:

> **Plan 36 min**
>
> HERE currently estimates 31 min. Your median across 10 similar trips is 36 min.

This is far more useful than silently replacing one ETA with another because the driver can see *why* JRI chose its planning number.

---

## 4. Personal Prediction Toggle

Add an explicit user preference.

### OFF

JRI uses HERE's routing and travel-time estimates normally.

### ON

JRI consults local trip history and produces a personal prediction when there is enough comparable evidence.

Suggested states:

- **Learning** — fewer than 5 comparable trips
- **Provisional** — 5–9 comparable trips
- **Established** — 10+ comparable trips
- **High confidence** — strong sample size with low variability

Do not pretend that five trips creates statistical certainty.

Five trips is enough to begin being useful, not enough to become dogmatic.

---

## 5. Breadcrumb Foundation

The breadcrumb system remains the raw observation layer.

A logical breadcrumb cadence of **10 seconds** is appropriate for JRI's use case.

HERE's own Route Matching documentation states that GPS traces may be dense or sparse and notes that roughly one point every 10 seconds, or every few hundred meters, is generally sufficient to determine the driven path for normal route-matching purposes.

The breadcrumb should contain only fields that are useful for reconstruction, quality filtering, and analysis.

Recommended logical record:

```text
timestamp
latitude
longitude
horizontalAccuracy
speed
course
flags
```

The app does **not** need to force the GPS radio to produce a hardware fix every exactly 10 seconds.

Core Location should deliver real location updates according to the active location session.

JRI then normalizes trustworthy observations into its own 10-second logical timeline.

Never synthesize a coordinate when no trustworthy location exists.

Record a gap.

---

## 6. Breadcrumb → Trip

Raw crumbs are grouped into a **Trip**.

A trip begins when JRI has evidence that meaningful travel has begun.

A trip ends after a sufficiently long stationary period or an explicit user action such as:

- Finish Drive
- End Route
- Arrived

A trip record should retain:

```text
tripID
startTimestamp
endTimestamp
originClusterID
destinationClusterID
elapsedTime
movingTime
dwellTime
distance
breadcrumbRange
routeSignature
vehicleProfileID
```

The route itself should not be identified only by origin and destination.

Two trips between the same locations can follow materially different paths.

---

## 7. Route Signatures

JRI needs to distinguish:

> “Same origin and destination”

from:

> “Same actual route.”

This is critical.

A user may deliberately test three ways to commute to the same destination.

Those should become three route variants rather than one mixed statistical bucket.

### Recommended method

1. Capture breadcrumb trace.
2. Map-match the trace to the road network.
3. Convert the driven path into a normalized sequence of road/link identifiers or simplified geometry.
4. Compare that sequence with known route variants.
5. Assign the trip to the closest existing variant or create a new variant.

HERE provides **Route Matching API v8**, which is designed specifically to:

- match GPS traces to the most probable road route,
- tolerate GPS error and gaps,
- return matched road/link information,
- support statistical analysis,
- support daily commute learning.

This is an unusually good fit for JRI.

---

## 8. A Very Important HERE Integration Opportunity

HERE's own Route Matching documentation describes a use case essentially identical to part of this concept:

> Learn a driver's daily commute path from GPS traces, store the important path information, and later send that path to HERE Routing to obtain current driving time and incidents.

That means JRI can combine:

### Personal history

“What route do I actually drive?”

with:

### Current network intelligence

“What is happening on that route right now?”

That becomes a powerful hybrid.

The user does not need to choose between:

- personal history,
- current traffic.

JRI can use both.

---

## 9. Personal Route Comparison

Suppose the user has driven three recurring variants.

### Route A — US-101
- 18 observations
- Median: 42 min
- P25: 39 min
- P75: 49 min
- Typical variability: moderate

### Route B — I-280
- 11 observations
- Median: 45 min
- P25: 42 min
- P75: 47 min
- Typical variability: low

### Route C — Surface streets
- 7 observations
- Median: 40 min
- P25: 34 min
- P75: 58 min
- Typical variability: high

A naive system chooses Route C because its median is 40.

A better intelligence layer recognizes that Route C is volatile.

JRI should distinguish:

- **fastest typical route**
- **most reliable route**
- **best route today**

That opens a much better driver conversation.

Example:

> **Fastest on average:** Surface streets  
> **Most reliable:** I-280  
> **Best right now:** US-101

Then JRMind can summarize what matters.

---

## 10. Why Median Should Be the Default Personal Statistic

Travel-time history contains outliers:

- accidents,
- road closures,
- fuel stops,
- missed turns,
- unusual loading delays,
- phone GPS gaps,
- weather events,
- one-off congestion.

A simple mean is easily pulled around by extreme observations.

For the first implementation, JRI should use:

> **Median trip duration**

rather than arithmetic average.

Also calculate:

- observation count,
- P25,
- P75,
- interquartile range,
- minimum,
- maximum,
- recency.

The median provides the central estimate.

The spread tells JRI whether that estimate is dependable.

---

## 11. Comparable Trip Buckets

Do not combine every historical trip blindly.

The personal predictor should select trips that are comparable to the trip being planned.

Start with:

### Required match
- same origin cluster,
- same destination cluster,
- same route variant where available,
- same vehicle profile where truck constraints matter.

### Time similarity
Bucket by useful periods such as:

```text
Early Morning
AM Commute
Midday
PM Commute
Evening
Overnight
```

The exact boundaries can be tuned later.

Day-of-week can also matter.

Do not over-segment too early.

If a user has only six observations, creating dozens of tiny buckets destroys the sample.

The model should become more specific as data accumulates.

---

## 12. Prediction Ladder

### 0–2 comparable trips

No personal prediction.

Show:

> Learning this route.

HERE remains authoritative.

### 3–4 trips

Show historical context but do not override planning ETA.

Example:

> You've driven this route 4 times. Typical time so far: 37 min.

### 5–9 trips

Enable a **provisional personal median**.

Show the sample size.

### 10+ trips

Use the personal model more confidently if variance is acceptable.

### High variability

Never hide uncertainty.

Example:

> Your trips vary widely: usually 34–52 min.

This is more honest and more useful than displaying “41 min” as fake precision.

---

## 13. Fusion Strategy

Do not use:

```text
Personal OR HERE
```

Use:

```text
Personal + HERE
```

Conceptually:

```text
PersonalBaseline
    = median(comparablePersonalTrips)

HERETypical
    = typicalDuration

HERELive
    = duration

CurrentTrafficDelta
    = HERELive - HERETypical
```

A simple early model could be:

```text
PersonalPrediction
    = PersonalBaseline + CurrentTrafficDelta
```

This is intentionally simple.

Example:

- Personal median = 36 min
- HERE typical = 31 min
- HERE live = 35 min
- Current network penalty = +4 min

JRI personal/current estimate:

```text
36 + 4 = 40 min
```

This gives JRI a personal baseline while still reacting to today's road conditions.

This should be tested empirically before becoming the final algorithm.

Do not add a mysterious machine-learning model until the simpler method has real-world data proving it is insufficient.

---

## 14. Confidence

Every personal prediction needs a confidence score based on evidence.

Inputs can include:

- number of comparable trips,
- recency,
- route similarity,
- time-of-day similarity,
- day-of-week similarity,
- variance,
- breadcrumb quality,
- map-match confidence.

Example internal confidence bands:

```text
insufficient
low
medium
high
```

The driver does not necessarily need to see a numeric 0–100 score.

A human-readable explanation is better.

Example:

> Based on 14 similar weekday trips.

That tells the user more than:

> Confidence: 87%.

---

## 15. Departure-Time Intelligence

This feature becomes especially powerful when the user has an arrival deadline.

The user says:

> I need to arrive by 8:00 AM.

JRI knows:

- personal travel prediction,
- personal reliability range,
- expected destination dwell,
- HERE current/forecast traffic,
- truck restrictions if applicable.

JRI can calculate:

```text
requiredDeparture
    = requiredArrival
    - predictedTravelTime
    - desiredArrivalBuffer
```

Example:

> **Leave by 7:12 AM**
>
> Your typical trip at this time is 38 minutes. I added 10 minutes because this route has varied between 35 and 45 minutes recently.

That is a real personal commuting assistant rather than another generic ETA display.

---

## 16. Dwell Intelligence

Breadcrumb density already gives JRI a dwell signal.

When consecutive crumbs remain inside a bounded location cluster, JRI can estimate:

- arrival,
- departure,
- total dwell.

Over repeated visits:

```text
Destination A
Visits: 27
Median dwell: 18 min
Typical range: 12–24 min
```

That can feed scheduling.

A delivery route can therefore estimate:

```text
Drive to Stop 1
+ expected dwell at Stop 1
+ drive to Stop 2
+ expected dwell at Stop 2
...
```

This gives JRI a **whole-run prediction**, not merely road travel time.

That distinction is important.

---

## 17. Blue-Sand Heatmap

The breadcrumb history also powers the personal heatmap.

The mental model remains:

> Every breadcrumb is one grain of blue sand.

Because the logical crumb interval is fixed:

```text
6 crumbs ≈ 1 minute
60 crumbs ≈ 10 minutes
360 crumbs ≈ 1 hour
```

Spatially bin crumbs into map cells or map-rendering heatmap points.

As density increases:

- opacity increases,
- intensity increases,
- optional radius/visual mass increases.

Stay within JRI's blue family.

Do not use red simply to mean high presence because red should remain available for warnings and route problems.

The heatmap can reveal:

- frequently traveled corridors,
- recurring docks,
- long dwell areas,
- commute patterns,
- repeated bottlenecks,
- places the driver spends meaningful time.

---

## 18. Heatmap vs Route Intelligence

The heatmap is a visualization.

It should **not** be the data model.

The underlying model remains:

```text
Breadcrumb
↓
Trip
↓
Matched Route Variant
↓
Origin/Destination clusters
↓
Travel statistics
↓
Dwell statistics
↓
Personal prediction
```

The heatmap simply visualizes one projection of those observations.

This prevents rendering concerns from contaminating the intelligence architecture.

---

## 19. Privacy Model

This feature becomes substantially more valuable if JRI can say:

> Your driving history stays on this device.

Recommended default:

- raw breadcrumbs stored locally,
- personal route models stored locally,
- raw breadcrumb retention limited,
- summarized route intelligence retained longer,
- no account-wide upload unless explicitly added later,
- clear delete-history control,
- clear pause-history control,
- clear Personal Travel Prediction toggle.

Location history is sensitive.

Treat privacy as part of the feature design, not legal copy added at the end.

---

## 20. Retention

Recommended:

### Raw crumbs
Keep approximately **30 days**.

Purpose:
- route reconstruction,
- debugging,
- recent heatmap,
- dwell recalculation,
- model improvement.

### Trips
Keep much longer.

Trips are compact.

### Route summaries
Keep indefinitely until the user deletes history.

Example:

```text
RouteVariant
originCluster
destinationCluster
routeSignature
sampleCount
medianDuration
p25Duration
p75Duration
medianDwell
lastObserved
```

Raw location history can expire without causing JRI to forget everything it learned.

---

## 21. Core Location Reality

Apple supports continuous/background location use, but it must be deliberately configured.

For modern Core Location, JRI should evaluate:

- `CLLocationUpdate.liveUpdates(...)`,
- `CLBackgroundActivitySession`,
- appropriate location authorization,
- Location Updates background capability,
- lifecycle restoration behavior.

Apple explicitly notes that background location should be used when real-time location is necessary, including navigation and precise path tracking.

This feature fits that category while an active trip is being recorded.

Do **not** continuously run navigation-grade GPS 24/7 just to build a lifestyle heatmap.

A clean product boundary is:

### Active trip / active learning
High-quality breadcrumb recording.

### Outside active trip
Use low-power mechanisms only if product requirements justify them and the user explicitly enables them.

---

## 22. JRI Intelligence Architecture

This feature fits the existing JRI philosophy extremely well.

```text
Core Location
      ↓
Breadcrumb Recorder
      ↓
Trip Builder
      ↓
HERE Route Matching
      ↓
Personal Route Memory
      ↓
Personal Predictor
      ↘
        Prediction Fact Packet
      ↗
HERE Routing / Traffic
      ↓
JRMind
      ↓
Driver-facing explanation
```

The predictor produces facts.

JRMind explains them.

JRMind must **not** calculate or invent the historical numbers.

This preserves the existing architectural rule:

> **The mind may not source facts.**

---

## 23. Suggested Fact Packet

A future personal prediction fact packet might look conceptually like:

```swift
struct JRPersonalTravelFacts {
    let originName: String
    let destinationName: String

    let hereLiveSeconds: Int
    let hereTypicalSeconds: Int?

    let personalMedianSeconds: Int?
    let personalP25Seconds: Int?
    let personalP75Seconds: Int?

    let comparableTripCount: Int
    let routeVariantCount: Int

    let recommendedSeconds: Int
    let recommendationSource: JRTravelPredictionSource

    let typicalDwellSeconds: Int?
    let confidence: JRPredictionConfidence
}
```

JRMind might then say:

> “HERE currently says 31 minutes. Your last 12 comparable trips have a median of 36, and today's traffic is running heavier than normal. I'd plan 40.”

The numbers come from deterministic services.

The phrasing comes from JRMind.

---

## 24. Automatic Route Experimentation

A particularly interesting product capability emerges naturally.

If the user has driven multiple paths between the same places, JRI can compare them automatically.

The user does not have to manually create:

- Route A,
- Route B,
- Route C.

Route Matching plus route signatures can discover variants from actual travel.

JRI can eventually say:

> You usually take US-101, but your I-280 trips at this hour have been 6 minutes more consistent.

Or:

> You've tried this surface-street route 8 times. It is sometimes faster, but it has much higher variability.

That is valuable because JRI learns from **behavior**, not configuration screens.

---

## 25. Ready to Roll Integration

Personal prediction should appear naturally inside the Ready to Roll briefing.

Example:

### READY TO ROLL

**South San Francisco**
- HERE now: 31 min
- Your typical time: 36 min
- Planned: **38 min**
- Based on 14 comparable trips

**Arrival**
- Planned arrival: 8:42 AM
- Customer opens: 8:00 AM
- Appointment: 9:00 AM

**J.R.**
> Your history runs about five minutes slower than HERE on this trip. I've planned 38 minutes today. You should arrive about 18 minutes before your appointment.

This is precisely the kind of intelligence layer that makes Ready to Roll different from an ordinary navigation summary.

---

## 26. MVP

Do not build the entire vision at once.

### Phase 1 — Learn
- record 10-second logical crumbs during active trips,
- identify trip start/end,
- persist trips,
- compute origin/destination clusters,
- calculate trip duration,
- calculate dwell,
- retain 30 days raw crumbs.

### Phase 2 — Recognize
- integrate HERE Route Matching,
- generate route signatures,
- identify repeated route variants,
- calculate median/P25/P75,
- show historical travel-time summary.

### Phase 3 — Predict
- add Personal Travel Prediction toggle,
- compare HERE live / HERE typical / personal baseline,
- produce provisional predictions after sufficient samples,
- expose confidence and sample count.

### Phase 4 — Recommend
- compare personal route variants,
- distinguish fastest vs most reliable,
- incorporate current HERE traffic,
- recommend route variant.

### Phase 5 — Intelligence
- feed deterministic prediction facts into JRMind,
- Ready to Roll briefing,
- departure-time recommendations,
- learned dwell incorporated into full-run ETA.

### Phase 6 — Visualization
- blue-sand heatmap,
- route history viewer,
- route variant comparison,
- tap a location to see visits/dwell/history.

---

## 27. Things Not to Do

Do not:

- replace HERE with a homegrown traffic engine,
- call five trips “AI,”
- average every trip between two coordinates,
- mix different route variants into one bucket,
- hide sample size,
- hide uncertainty,
- let JRMind invent ETA math,
- store unlimited raw GPS forever by default,
- continuously run navigation-grade GPS without a clear active-trip reason,
- use the heatmap as the underlying storage model,
- blindly select the historically fastest route without considering variability,
- silently override HERE with personal history.

---

## 28. Product Positioning

The strongest sentence is still:

> **HERE knows the roads. JRI learns the run.**

For consumer commuting, an alternate expression could be:

> **Traffic knows everyone. JRI learns you.**

The core differentiation is not simply “better traffic.”

It is:

> **Personal travel intelligence derived from the driver's own repeated experience, fused with current road intelligence.**

That is a credible, understandable, and technically achievable product direction.

---

## 29. Research Basis

### HERE Routing API v8 — Traffic in Routing
HERE documents time-aware routing that incorporates live traffic, historical traffic patterns, and time-dependent restrictions.

https://docs.here.com/routing/docs/routing-v8-traffic-in-routing

### HERE Routing API v8 — Duration, baseDuration, typicalDuration
HERE distinguishes current/dynamic duration, historical typical duration, and free-flow base duration.

https://docs.here.com/routing/docs/routing-v8-duration

### HERE Route Matching API v8 — Introduction
HERE's Route Matching service matches GPS traces to road routes and supports statistical analysis.

https://docs.here.com/routing/docs/intro-route-matching

### HERE Route Matching — Match GPS traces
HERE specifically identifies learning a driver's daily commute path and later using that path with HERE Routing for current traffic and incidents as a use case.

https://docs.here.com/routing/docs/match-traces-to-routes

### HERE Route Matching — Trace density
HERE states that approximately one GPS point every 10 seconds or every few hundred meters is generally sufficient for driven-path determination in normal route-matching use cases.

https://docs.here.com/routing/docs/trace-files

### HERE Routing API — Alternative routes
HERE can return alternative routes that can be compared with learned personal route variants.

https://docs.here.com/routing/docs/routing-v8-get-alternative-routes

### Apple Core Location — Background updates
Apple documents background location behavior, Location Updates background capability, and modern background activity sessions.

https://developer.apple.com/documentation/corelocation/handling-location-updates-in-the-background

### Apple Core Location
Apple documents live updates, standard location services, background sessions, authorization, accuracy, and location-update diagnostics.

https://developer.apple.com/documentation/corelocation

---

## 30. Decision

**Build the breadcrumb system as a personal observation layer.**

Do not think of it merely as GPS history.

It is the source data for:

- personal ETA,
- learned commute time,
- route comparison,
- route reliability,
- dwell,
- departure planning,
- recurring-run intelligence,
- heatmaps,
- J.R. explanations,
- Ready to Roll confidence.

The product loop becomes:

```text
DRIVE
  ↓
OBSERVE
  ↓
LEARN
  ↓
COMPARE
  ↓
PREDICT
  ↓
EXPLAIN
  ↓
DRIVE SMARTER
```

Every completed trip makes JRI slightly more useful to that specific driver.

That is the feature.

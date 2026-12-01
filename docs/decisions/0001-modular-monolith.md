# ADR 0001: Keep a modular monolith with layer folders

Context: One Flutter app, one backend, one owner, zero-cost constraint. About 26k lines in screens, 114 service files.

Options: (a) feature-sliced folders now, (b) layered split with ports/adapters everywhere, (c) keep screens/services/widgets and extract incrementally.

Decision: (c). Moving 190 files to feature folders would touch every import for no behavior gain and would risk regressions in a product with no device testing yet.

Benefits: no churn, tests stay valid, extraction can follow real pain (chat_screen size, untestable initState calls).
Costs: feature ownership is implicit; chat_screen stays large until extracted.
Revisit when: a second contributor joins, services start importing each other circularly, or extraction of chat_screen shows the folder layout is the blocker.

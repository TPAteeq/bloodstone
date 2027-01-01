# The queue in five minutes

---

## What happens to a job

```mermaid
flowchart LR
  A[New job] --> B[(Queue)]
  B --> C[Worker]:::key
  C --> D[Saved]
  C --> B
```

- A worker **leases** a job, so nobody else takes it
- A failed job waits 1, 4 and 16 seconds
- After that, a person looks at it

note: Show the whiteboard picture if somebody asks about leases.

---

## Questions?

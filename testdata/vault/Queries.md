---
kind: overview
due: 2026-12-24
---
# Queries

Blocks for the Dataview and Tasks plugins, and an inline one: due `= this.due`, that is in `= this.due - date(today)`,
next to [[Garden plan]] with `= length([[Garden plan]].file.inlinks)` links. This is only code: `= 1 + 1`. This one fails: `= hash(this.due)`.

## A table

```dataview
TABLE sow AS "Sow on", days, beside
FROM "Seeds"
WHERE days
SORT days DESC
LIMIT 5
```

## Groups

```dataview
LIST rows.file.link
FROM "Seeds"
WHERE kind
GROUP BY kind
```

## Tasks

```dataview
TASK
FROM "Chores"
WHERE !completed
LIMIT 4
```

```tasks
not done
due before 2027-01-01
sort by due
group by priority
```

## A month

```dataview
CALENDAR file.day
FROM "Diary"
```

## Words

```query
path:chores "pear tree"
```

```query
path:Seeds (sow OR water) -[kind:tool]
```

- A list with a query in it

  ```dataview
  LIST WITHOUT ID file.name FROM "Diary" LIMIT 2
  ```

## What does not work

```dataview
LIST WHERE hash(file.name) = 1
```

```dataviewjs
dv.list(dv.pages().file.name)
```

```tasks
filter by function task.isDone
```

```query
seeds match-case:Pears
```

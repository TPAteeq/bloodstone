# Diagrams

```mermaid
flowchart LR
    A[Seed] -->|grows into| B[Plant]
```

## A longer one

```mermaid
flowchart TD
    plan[Plan the beds] --> soil{Is the soil warm?}
    soil -->|yes| sow[Sow the beans]:::key
    soil -->|not yet| wait([Wait a week])
    wait --> soil
    sow --> water[(Rain barrel)]
    subgraph Shed
        water --> can((Can))
        can -.-> tools[Tools and<br>twine]
    end
    tools ==> harvest{{Harvest}}
```

## Shares

```mermaid
pie showData
    title Beds
    "beans" : 3
    "herbs" : 1
```

## Numbers

```mermaid
xychart-beta
    title "Rain and harvest"
    x-axis [April, May, June, July, August, September]
    y-axis "Litres" 0 --> 120
    bar "Rain" [40, 62, 85, 110, 71, 30]
    line "Harvest" [0, 12, 35, 80, 95, 60]
```

```mermaid
xychart-beta horizontal
    title "Seeds per packet"
    x-axis [Beans, "Sweet peas, climbing", Carrots, Lettuce]
    y-axis "Seeds" 0 --> 1500
    bar [45, 30, 1250, 900]
```

## What to do first

```mermaid
quadrantChart
    title Garden jobs
    x-axis Little work --> Much work
    y-axis Small gain --> Large gain
    quadrant-1 Plan for it
    quadrant-2 Do it now
    quadrant-3 When it rains
    quadrant-4 Leave it
    Mulch the beds: [0.25, 0.8]
    Water the beans: [0.3, 0.76]
    New greenhouse: [0.9, 0.85]
    Paint the fence: [0.75, 0.2]
    Sort the seeds: [0.2, 0.3]
```

## A talk

```mermaid
sequenceDiagram
    autonumber
    actor Gardener
    participant Bed
    participant Sky as The sky<br/>above
    Gardener->>+Bed: Are you dry?
    Bed-->>-Gardener: Very dry.
    loop Every evening
        Gardener->>Gardener: Fill the can
        alt it rains
            Sky-)Bed: Rain
        else it is dry
            Gardener->>Bed: Water
        end
    end
    Note over Gardener,Bed: Both can rest
    Note right of Sky: Clouds
    rect rgb(80, 120, 255)
        Gardener-xSky: Stop!
    end
```

## A plan

```mermaid
gantt
    title Beds in spring
    dateFormat YYYY-MM-DD
    excludes weekends
    section Soil
    Clear the roots :done, clear, 2026-03-02, 4d
    Add compost :active, compost, after clear, 5d
    section Plants
    Sow beans :crit, sow, after compost, 3d
    First leaf :milestone, leaf, 2026-03-28, 0d
    Water every day :water, after sow, 2w
```

## States

```mermaid
stateDiagram-v2
    [*] --> Seed
    Seed --> Growing : water
    state Growing {
        [*] --> Leaf
        Leaf --> Flower
        Flower --> [*]
    }
    state ripe <<choice>>
    Growing --> ripe
    ripe --> Eaten : ripe
    ripe --> Compost : too old
    Eaten --> [*]
    Compost --> [*]
    note right of Seed
        Keep it dry
        until spring
    end note
```

## Classes

```mermaid
classDiagram
    class Plant {
        <<abstract>>
        +String name
        +int height
        +grow(days int) void
    }
    Plant <|-- Bean
    Plant <|-- Herb : is a
    Bed "1" *-- "many" Plant : holds
    Bed ..> Water : needs
    Bean : +climb()
    class Water
```

## Tables

```mermaid
erDiagram
    BED ||--o{ PLANT : holds
    PLANT }|..|{ GARDENER : "is watered by"
    PLANT {
        int id PK
        string name "as on the packet"
        date sown
    }
    GARDENER |o--|| SHED : has
```

## Thoughts

```mermaid
mindmap
  root((The garden))
    Beds
      Beans
      Herbs
        Thyme
        Mint, in a pot
    Water
      Rain barrel
      ::icon(fa fa-tint)
      Can
    Friends
      ("Bees and<br>butterflies")
```

## Times

```mermaid
timeline
    title A year of beans
    section Spring
        March : Dig the bed : Buy seeds
        April : Sow
    section Summer
        June : Water : Tie them up
        August : Pick
             : Eat
```

## Not drawn yet

```mermaid
gitGraph
    commit
```

```mermaid
flowchart TD
    A --> B
    B --> [
```

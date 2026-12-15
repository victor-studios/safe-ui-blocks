/// The view the example starts with: the "every leaf block" case from
/// `fixtures/cases.json` in the repository. The content is made up.
const startingView = r'''
{
  "title": "Every block",
  "blocks": [
    {
      "block": "heading",
      "text": "Trail shoes",
      "sub": "Example Shop"
    },
    {
      "block": "image",
      "url": "https://example.com/shoe.jpg",
      "alt": "A grey trail shoe"
    },
    {
      "block": "gallery",
      "images": [
        {
          "url": "https://example.com/1.jpg",
          "alt": "Side"
        },
        {
          "url": "https://example.com/2.jpg"
        }
      ]
    },
    {
      "block": "text",
      "text": "Light shoes for rocky paths. Made-up product, for illustration only."
    },
    {
      "block": "facts",
      "rows": [
        {
          "label": "Weight",
          "value": "280 g"
        },
        {
          "label": "Drop",
          "value": "6 mm"
        }
      ]
    },
    {
      "block": "price",
      "amount": 1999,
      "currency": "EUR",
      "note": "example price"
    },
    {
      "block": "rating",
      "value": 4.5,
      "count": 12
    },
    {
      "block": "chips",
      "items": [
        "Trail",
        "Waterproof"
      ]
    },
    {
      "block": "list",
      "items": [
        "Rinse after use",
        "Dry away from heat"
      ],
      "ordered": false
    },
    {
      "block": "table",
      "columns": [
        "Size",
        "Length"
      ],
      "rows": [
        [
          "42",
          "27 cm"
        ],
        [
          "43",
          "27.5 cm"
        ]
      ]
    },
    {
      "block": "chart",
      "kind": "bars",
      "title": "Example data",
      "points": [
        {
          "label": "Mon",
          "value": 3
        },
        {
          "label": "Tue",
          "value": -1.5
        }
      ]
    },
    {
      "block": "map",
      "label": "Example Shop",
      "lat": 46.05,
      "lng": 14.5
    },
    {
      "block": "timeline",
      "events": [
        {
          "when": "Day 1",
          "what": "Order placed"
        },
        {
          "when": "Day 3",
          "what": "Order delivered"
        }
      ]
    },
    {
      "block": "steps",
      "steps": [
        "Open the box",
        "Try them on"
      ]
    },
    {
      "block": "progress",
      "label": "Steps today",
      "value": 4200,
      "of": 10000
    },
    {
      "block": "link",
      "label": "Size guide",
      "url": "https://example.com/sizes"
    },
    {
      "block": "action",
      "label": "Show other colours",
      "ask": "Show me this shoe in other colours"
    }
  ]
}
''';

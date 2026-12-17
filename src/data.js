export const DATA = {
  "types": {
    "rescue": {
      "label": "Rescue",
      "color": "#b64039",
      "icon": "!"
    },
    "adoption": {
      "label": "Adoption",
      "color": "#25634c",
      "icon": "♥"
    },
    "foster": {
      "label": "Foster",
      "color": "#785da0",
      "icon": "⌂"
    },
    "lost": {
      "label": "Lost",
      "color": "#b17b24",
      "icon": "?"
    },
    "found": {
      "label": "Found",
      "color": "#b17b24",
      "icon": "✓"
    },
    "resource": {
      "label": "Vets & services",
      "color": "#38668f",
      "icon": "+"
    },
    "showcase": {
      "label": "Pet showcase",
      "color": "#cc6d99",
      "icon": "♥"
    },
    "event": {
      "label": "Events",
      "color": "#b17b24",
      "icon": "calendar"
    },
    "support": {
      "label": "Community support",
      "color": "#ef9e7b",
      "icon": "♥"
    }
  },
  "statuses": {
    "rescue": [
      "Reported",
      "Acknowledged",
      "Responder assigned",
      "Transport arranged",
      "At vet",
      "Recovering",
      "Resolved",
      "Unable to locate"
    ],
    "adoption": [
      "Available",
      "Screening",
      "Meet scheduled",
      "Trial placement",
      "Adopted",
      "Withdrawn"
    ],
    "foster": [
      "Needed",
      "Screening",
      "Matched",
      "In foster care",
      "Completed",
      "Withdrawn"
    ],
    "lost": [
      "Missing",
      "Sighted",
      "Reunited",
      "Closed"
    ],
    "found": [
      "Found",
      "Owner verification",
      "Reunited",
      "Closed"
    ],
    "resource": [
      "Available",
      "Temporarily unavailable",
      "Closed"
    ],
    "showcase": [
      "Published",
      "Looking for playmates",
      "Archived"
    ],
    "event": [
      "Registration open",
      "Full",
      "Cancelled",
      "Completed"
    ],
    "support": [
      "Needed",
      "Partially fulfilled",
      "Fulfilled",
      "Closed"
    ]
  },
  "areas": {
    "Indiranagar": [
      12.9784,
      77.6408
    ],
    "Koramangala": [
      12.9352,
      77.6245
    ],
    "Whitefield": [
      12.9698,
      77.7499
    ],
    "Hebbal": [
      13.0358,
      77.597
    ],
    "Yelahanka": [
      13.1007,
      77.5963
    ],
    "Jayanagar": [
      12.925,
      77.5938
    ],
    "HSR Layout": [
      12.9116,
      77.6389
    ],
    "Bellandur": [
      12.9259,
      77.6761
    ],
    "Malleshwaram": [
      13.0035,
      77.5648
    ],
    "Bagalur": [
      13.134,
      77.668
    ],
    "Dommasandra": [
      12.8765,
      77.7502
    ],
    "JP Nagar": [
      12.9063,
      77.5857
    ],
    "RR Nagar": [
      12.9145,
      77.5196
    ],
    "Marathahalli": [
      12.9591,
      77.6974
    ]
  },
  "seed": {
    "cases": [
      {
        "id": "PM-101",
        "type": "rescue",
        "title": "Injured indie near a residential road",
        "species": "Dog",
        "area": "Indiranagar",
        "lat": 12.9784,
        "lng": 77.6408,
        "urgency": "Critical",
        "status": "Reported",
        "description": "Sample case: dog appears unable to bear weight. A trained responder and veterinary assessment are needed. No real animal is associated with this listing.",
        "created": "2026-12-16T09:04:05.235Z",
        "updated": "2026-12-16T09:04:05.235Z",
        "demo": true,
        "mine": false,
        "visibility": "approximate",
        "reporter": "Demo community member",
        "age": "Unknown",
        "sex": "Unknown",
        "count": 1,
        "updates": [
          {
            "text": "Fictional sample listing created.",
            "at": "2026-12-16T09:04:05.235Z"
          }
        ],
        "needs": "Trained rescuer, vet assessment, safe transport",
        "condition": "Possible leg injury",
        "mobile": "Yes"
      },
      {
        "id": "PM-102",
        "type": "adoption",
        "title": "Milo, a gentle indie pup",
        "species": "Dog",
        "area": "Koramangala",
        "lat": 12.9352,
        "lng": 77.6245,
        "urgency": "Routine",
        "status": "Available",
        "description": "Sample adoption profile. Milo is playful and affectionate. A patient household and an adoption screening are recommended.",
        "created": "2026-12-15T22:04:05.235Z",
        "updated": "2026-12-15T22:04:05.235Z",
        "demo": true,
        "mine": false,
        "visibility": "approximate",
        "reporter": "Demo community member",
        "age": "4 months",
        "sex": "Male",
        "count": 1,
        "updates": [
          {
            "text": "Fictional sample listing created.",
            "at": "2026-12-15T22:04:05.235Z"
          }
        ],
        "vaccination": "First dose reported",
        "sterilized": "Not yet",
        "temperament": "Friendly, playful",
        "requirements": "Adult adopter, family consent, meet and greet"
      },
      {
        "id": "PM-103",
        "type": "foster",
        "title": "Temporary home for two kittens",
        "species": "Cat",
        "area": "Whitefield",
        "lat": 12.9698,
        "lng": 77.7499,
        "urgency": "High",
        "status": "Needed",
        "description": "Sample foster request for two kittens needing a quiet temporary space.",
        "created": "2026-12-16T04:04:05.235Z",
        "updated": "2026-12-16T04:04:05.235Z",
        "demo": true,
        "mine": false,
        "visibility": "approximate",
        "reporter": "Demo community member",
        "age": "8 weeks",
        "sex": "Unknown",
        "count": 2,
        "updates": [
          {
            "text": "Fictional sample listing created.",
            "at": "2026-12-16T04:04:05.235Z"
          }
        ],
        "duration": "2–3 weeks",
        "needs": "Indoor foster, daily care"
      },
      {
        "id": "PM-104",
        "type": "lost",
        "title": "Missing tabby cat, Luna",
        "species": "Cat",
        "area": "Yelahanka",
        "lat": 13.1007,
        "lng": 77.5963,
        "urgency": "High",
        "status": "Missing",
        "description": "Sample missing pet notice. Grey tabby with a white chest; avoid chasing. All sightings are fictional.",
        "created": "2026-12-16T02:04:05.235Z",
        "updated": "2026-12-16T02:04:05.235Z",
        "demo": true,
        "mine": false,
        "visibility": "approximate",
        "reporter": "Demo community member",
        "age": "2 years",
        "sex": "Female",
        "count": 1,
        "updates": [
          {
            "text": "Fictional sample listing created.",
            "at": "2026-12-16T02:04:05.235Z"
          }
        ],
        "identification": "Grey tabby, white chest",
        "lastSeen": "2026-12-16T02:04:05.235Z"
      },
      {
        "id": "PM-105",
        "type": "rescue",
        "title": "Bird with a suspected wing injury",
        "species": "Bird",
        "area": "Hebbal",
        "lat": 13.0358,
        "lng": 77.597,
        "urgency": "High",
        "status": "Acknowledged",
        "description": "Sample report. A qualified bird or wildlife responder is needed. Do not attempt to handle unfamiliar wildlife.",
        "created": "2026-12-16T06:04:05.235Z",
        "updated": "2026-12-16T06:04:05.235Z",
        "demo": true,
        "mine": false,
        "visibility": "approximate",
        "reporter": "Demo community member",
        "age": "Unknown",
        "sex": "Unknown",
        "count": 1,
        "updates": [
          {
            "text": "Fictional sample listing created.",
            "at": "2026-12-16T06:04:05.235Z"
          }
        ],
        "condition": "Possible wing injury",
        "needs": "Specialist responder"
      },
      {
        "id": "PM-106",
        "type": "adoption",
        "title": "Pepper, an affectionate adult cat",
        "species": "Cat",
        "area": "Jayanagar",
        "lat": 12.925,
        "lng": 77.5938,
        "urgency": "Routine",
        "status": "Available",
        "description": "Sample adoption profile. Pepper likes quiet spaces and gentle introductions.",
        "created": "2026-12-15T14:04:05.235Z",
        "updated": "2026-12-15T14:04:05.235Z",
        "demo": true,
        "mine": false,
        "visibility": "approximate",
        "reporter": "Demo community member",
        "age": "3 years",
        "sex": "Female",
        "count": 1,
        "updates": [
          {
            "text": "Fictional sample listing created.",
            "at": "2026-12-15T14:04:05.235Z"
          }
        ],
        "vaccination": "Reported up to date",
        "sterilized": "Reported yes",
        "temperament": "Calm, indoor",
        "requirements": "Secure windows and indoor care"
      },
      {
        "id": "PM-107",
        "type": "found",
        "title": "Friendly dog with a blue collar",
        "species": "Dog",
        "area": "HSR Layout",
        "lat": 12.9116,
        "lng": 77.6389,
        "urgency": "Routine",
        "status": "Found",
        "description": "Sample found pet notice. Proof of ownership should be required before reunion.",
        "created": "2026-12-16T00:04:05.235Z",
        "updated": "2026-12-16T00:04:05.235Z",
        "demo": true,
        "mine": false,
        "visibility": "approximate",
        "reporter": "Demo community member",
        "age": "Unknown",
        "sex": "Unknown",
        "count": 1,
        "updates": [
          {
            "text": "Fictional sample listing created.",
            "at": "2026-12-16T00:04:05.235Z"
          }
        ],
        "identification": "Blue collar; other markings withheld",
        "lastSeen": "2026-12-16T00:04:05.235Z"
      },
      {
        "id": "PM-108",
        "type": "resource",
        "title": "Example community animal care hub",
        "species": "Other",
        "area": "Bellandur",
        "lat": 12.9259,
        "lng": 77.6761,
        "urgency": "Routine",
        "status": "Available",
        "description": "Fictional resource listing demonstrating how a clinic or NGO profile would appear. Not an actual service provider.",
        "created": "2026-12-15T04:04:05.235Z",
        "updated": "2026-12-15T04:04:05.235Z",
        "demo": true,
        "mine": false,
        "visibility": "approximate",
        "reporter": "Demo community member",
        "age": "Unknown",
        "sex": "Unknown",
        "count": 1,
        "updates": [
          {
            "text": "Fictional sample listing created.",
            "at": "2026-12-15T04:04:05.235Z"
          }
        ],
        "resourceKind": "Community care",
        "services": "Referral, rescue coordination",
        "hours": "Not real"
      },
      {
        "id": "PM-109",
        "type": "rescue",
        "title": "Street dog receiving treatment",
        "species": "Dog",
        "area": "Malleshwaram",
        "lat": 13.0035,
        "lng": 77.5648,
        "urgency": "High",
        "status": "At vet",
        "description": "Sample case already under care. Follow the case timeline for updates.",
        "created": "2026-12-15T19:04:05.235Z",
        "updated": "2026-12-15T19:04:05.235Z",
        "demo": true,
        "mine": false,
        "visibility": "approximate",
        "reporter": "Demo community member",
        "age": "Unknown",
        "sex": "Unknown",
        "count": 1,
        "updates": [
          {
            "text": "Fictional sample listing created.",
            "at": "2026-12-15T19:04:05.235Z"
          }
        ],
        "condition": "Under veterinary assessment",
        "needs": "Recovery support"
      },
      {
        "id": "PM-110",
        "type": "adoption",
        "title": "Coco, a curious kitten",
        "species": "Cat",
        "area": "Bagalur",
        "lat": 13.134,
        "lng": 77.668,
        "urgency": "Routine",
        "status": "Available",
        "description": "Sample adoption listing for a curious kitten.",
        "created": "2026-12-15T18:04:05.235Z",
        "updated": "2026-12-15T18:04:05.235Z",
        "demo": true,
        "mine": false,
        "visibility": "approximate",
        "reporter": "Demo community member",
        "age": "5 months",
        "sex": "Male",
        "count": 1,
        "updates": [
          {
            "text": "Fictional sample listing created.",
            "at": "2026-12-15T18:04:05.235Z"
          }
        ],
        "vaccination": "Unknown",
        "sterilized": "Unknown",
        "temperament": "Curious, gentle"
      },
      {
        "id": "PM-111",
        "type": "rescue",
        "title": "Example rescue successfully resolved",
        "species": "Dog",
        "area": "JP Nagar",
        "lat": 12.9063,
        "lng": 77.5857,
        "urgency": "Routine",
        "status": "Resolved",
        "description": "Fictional completed rescue; shown when closed cases are included.",
        "created": "2026-12-15T02:04:05.235Z",
        "updated": "2026-12-15T02:04:05.235Z",
        "demo": true,
        "mine": false,
        "visibility": "approximate",
        "reporter": "Demo community member",
        "age": "Unknown",
        "sex": "Unknown",
        "count": 1,
        "updates": [
          {
            "text": "Fictional sample listing created.",
            "at": "2026-12-15T02:04:05.235Z"
          }
        ]
      }
    ],
    "saved": [],
    "activity": []
  }
};

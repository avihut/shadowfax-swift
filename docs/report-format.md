# The report format

A report is one zip file. An email, a server, an issue tracker and an agent all receive the same thing, and reports from Android will have the same form. This page is all a reader needs. It describes format **1**.

`tools/read-report` is one reader of it: `mise run read-report <report.zip>` prints what is in a report, the summary and the values.

## The layout

The zip holds one folder, and everything is in it:

```
report-20261231T094105Z.zip
└── report-20261231T094105Z/
    ├── report.json        the list of everything
    ├── summary.txt        a short summary for a person
    └── parts/
        ├── 1-picture.png
        ├── 2-recording.m4a
        ├── 3-values.json
        ├── 4-text.txt
        └── 5-file.sqlite
```

The folder's name is the date and time the report was made, in UTC. Don't depend on it: find the one `report.json` that is one folder deep, and read every other path from that folder.

The names of the files under `parts/` are made by the writer of the report. They never come from a title or from the reporter. A name is made of ASCII letters, digits, `.`, `-` and `_`, doesn't start with a `.`, and is different from every other. A part with no plain ending has a name without one. Take the path from the list and don't build it from these parts.

A report that holds no parts may have no `parts/` folder.

## report.json

One JSON object, in UTF-8.

| Field | Type | May be missing | What it is |
| --- | --- | --- | --- |
| `format` | number | No | The format's number. This page is `1` |
| `created` | string | No | When the report was made, in UTC, as exactly `YYYY-MM-DDThh:mm:ssZ`, such as `2026-12-31T09:41:05Z`: no fraction of a second, and `Z`, never an offset |
| `message` | string | No | The reporter's words. Empty when they wrote none |
| `kind` | string | Yes | `issue` or `feedback` |
| `cause` | string | Yes | What set the report off, such as `shake` |
| `system` | object | Yes | `name` (such as `iOS`) and `version` (such as `26.2`) of the operating system |
| `device` | object | Yes | `model`: the hardware's model identifier, such as `iPhone18,3`. It is the same for every phone of that model |
| `parts` | array | No | The parts, in the order they were added. The composer shows the pictures first. It may be empty |

Each entry of `parts`:

| Field | Type | May be missing | What it is |
| --- | --- | --- | --- |
| `title` | string | No | What the part is called. The reporter may have seen it under another name, in their own language, which the report doesn't hold. Any text: it may be empty, repeat another or hold line breaks |
| `kind` | string | No | `picture`, `recording`, `file`, `text` or `values` |
| `file` | string | No | Where the part is, from the report's folder: `parts/…` |
| `size` | number | No | The file's size in bytes |

```json
{
  "cause": "shake",
  "created": "2026-12-31T09:41:05Z",
  "device": { "model": "iPhone18,3" },
  "format": 1,
  "kind": "issue",
  "message": "The map stays grey after I open a trip from the list.",
  "parts": [
    { "file": "parts/1-picture.png", "kind": "picture", "size": 68, "title": "Screenshot" },
    { "file": "parts/2-values.json", "kind": "values", "size": 90, "title": "Map" }
  ],
  "system": { "name": "iOS", "version": "26.2" }
}
```

### The kinds of part

| Kind | The file |
| --- | --- |
| `picture` | An image. Its ending says which: `png`, `jpg`, `heic` and so on |
| `recording` | Sound or video |
| `text` | Plain text in UTF-8, ending in `.txt` |
| `values` | The app's own values, as below |
| `file` | Anything else |

### A values file

A JSON array, in the order the app wrote the values, so that no reader has to keep the order of an object's keys:

```json
[
  { "name": "smoothing", "value": 4.5 },
  { "name": "raw points", "value": true },
  { "name": "last sync", "value": "2026-12-31T09:40:58Z" }
]
```

A `value` is a string, a number or a Boolean. A date is a string in the form of `created`. A number JSON can't write, such as NaN, or a whole number too large for a signed 64-bit one, is a string. A name may appear twice.

## summary.txt

Always there, also in a report with no words and no parts. Plain text in UTF-8: the reporter's words, when the report was made, on what, and one line for each part. It is for a person. Its wording is not part of the format and may change, so read `report.json` instead of it.

## What is never in a report

No id of the device or of the person: not the device's name or identifiers, and not the user's name. The package reads the iPhone model and the iOS version, and nothing else about the device.

The package doesn't look inside what an app or a reporter attaches. A picture or a video may carry where and when it was taken, and a file or a value may carry anything.

The zip's own records hold each file's modification time, in local and in UTC time, its permissions, and the numeric user and group ids of the process that made it. On an iPhone these two numbers are the same for every app on every phone. Take dates from `report.json`.

## The zip

A standard zip, with stored or deflated entries. A large report uses the 64-bit form of zip (Zip64), so a reader needs to know it past 4 GB.

## Reading a report safely

A report can come from anyone.

- Accept a `file` only if it is `parts/` followed by one plain name, as above, and the entry is a regular file and not a link. Refuse a list that names a file twice.
- Show titles, words and values as text. Take out control characters before printing them in a terminal.
- Limit how much you unpack.

## What a later version may change

Without raising `format`, a writer may add new fields to `report.json`, to a part and to a value's entry, new kinds of part, new values of `kind` and `cause`, and new files beside `summary.txt`. A reader ignores a field it doesn't know, and treats a part of a kind it doesn't know as a file.

`format` rises when a reader of the older number would misread the report. A reader that meets a higher number than it knows should say so and stop.

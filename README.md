# MarketHub

MarketHub is a swift vapor server app, which will update a PostgreSQL Database with all the cryptocurrencies defined in the Symbols.config file. 
It then continuously updates the database with these symbols, and provides a REST API for querying the data.

## Dev Guidelines
In this project i do not accept any LLM generated code. I am allowed to use AI for help, but never to generate code. Autocompletions are accepted.

## Getting Started

To build the project using the Swift Package Manager, run the following command in the terminal from the root of the project:
```bash
swift build
```

To run the project and start the server, use the following command:
```bash
swift run
```

To execute tests, use the following command:
```bash
swift test
```

## Database Development

See [DATABASE.md](DATABASE.md) for the PostgreSQL container workflow, migrations, testing lifecycle, debugging, resets, backups, and production direction.

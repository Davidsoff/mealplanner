# Mealplanner

A simple meal planning application for LAN-only use.

## Prerequisites

- **Elixir** 1.14+ ([Install guide](https://elixir-lang.org/install.html))
- **Erlang/OTP** 24+ (usually installed alongside Elixir)
- **Node.js** 18+ (for assets)
- **npm** (comes with Node.js)

## Setup

1. Install Elixir dependencies:
   ```bash
   mix deps.get
   ```

2. Install JavaScript dependencies:
   ```bash
   cd assets && npm install && cd ..
   ```

3. Build assets:
   ```bash
   cd assets && npm run build && cd ..
   ```

## Running the Application

### Development

Start the Phoenix server:

```bash
mix phx.server
```

Now you can visit [`localhost:4000`](http://localhost:4000) from your browser.

### Production Release

First, generate a release:

```bash
mix phx.gen.release
```

Then run the release:

```bash
./build/start
```

## Project Structure

```
mealplanner/
├── assets/           # Frontend assets (JS, CSS, Tailwind)
├── config/          # Application configuration
├── lib/
│   ├── mealplanner/           # Application business logic
│   └── mealplanner_web/       # Web interface (controllers, liveviews)
├── priv/
│   ├── recipes/     # Cooklang recipe files
│   └── static/      # Compiled assets
└── test/            # Tests
```

## Environment Variables

- `SECRET_KEY_BASE` - Required for production (generate with `mix phx.gen.secret`)
- `LIVE_VIEW_SIGNING_SALT` - Required for production (generate with `mix phx.gen.secret`)
- `RECIPES_PATH` - Path to recipes directory (default: `priv/recipes`)
- `RECIPES_REPO` - Git repository URL for remote recipes (optional)

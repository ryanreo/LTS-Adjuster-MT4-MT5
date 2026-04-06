# LTS Adjuster (MT4 & MT5 Compatible)

An institutional-grade, cross-platform Expert Advisor (EA) for MetaTrader 4 and MetaTrader 5 that provides an interactive on-chart UI to automatically calculate and execute the precise Lot Size required to strictly manage risk based on exact price levels.

## Features
- **MT4 & MT5 Dual Compatibility:** Uses a unified codebase (`.mq5`) that compiles seamlessly on both platforms natively.
- **Dynamic Risk Sizing:** Calculates precise lot sizes by bridging exact mathematical `Trade Tick Size` and `Trade Tick Value` logic to bypass broker "Pip" uncertainties (like Gold, Crypto, or Indices).
- **Exact Chart Prices:** Works via absolute stop-loss exact-price targets, not arbitrary pips, identical to professional backtesting systems.
- **Auto Take-Profit Linkage:** Automatically calculates a 1:1 risk-to-reward target (fully customizable).
- **Interactive UI Panel:** Draggable inputs for Risk %, Balance verification, Error warnings, and immediate One-Click Execution for BUY and SELL directly from the chart.
- **Volume Confinement Safety:** Hard-caps and warns the user actively if their requested target breaches their broker's absolute maximum or minimum trading volume limits.

## Installation & Deployment

1. **Clone the Source:**
   Open the codebase in your desired location or run `git clone https://github.com/ryanreo/LTS-Adjuster-MT4-MT5.git`.
2. **Move to MetaTrader:**
   Place `LotSizeCalculator.mq5` into your MetaTrader `MQL4/Experts/` (for MT4) or `MQL5/Experts/` (for MT5) folder.  
   *(You can find these folders by clicking `File` > `Open Data Folder` in MetaTrader).*
3. **Compile:**
   Open the file in **MetaEditor** (press F4 in MetaTrader) and click **Compile** (F7). It will natively interpret the compatibility macros.
4. **Attach to Chart:**
   In your MetaTrader terminal, open the **Navigator** (`CTRL+N`), find the EA under "Expert Advisors", and drag it onto your desired chart.
5. **Enable Algo Trading:**
   Make sure you check **"Allow Live Trading"** (MT4) or **"Allow Algo Trading"** (MT5) in the popup window, and ensure the master "Auto Trading" button on your top toolbar is green.

## Usage
- Adjust **Risk %** using the `-` / `+` buttons or by manually typing a value.
- Type your exact invalidation price into the **Stop Loss (Price)** field. The EA will instantly lock onto the exact lot size required to cap your loss at the mathematically targeted Risk Amount.
- Verify the **CALCULATED LOT SIZE**. If you see a warning status at the bottom, your broker's volume constraints are interacting with the math. 
- Click **SELL NOW** or **BUY NOW** to execute instantly via the on-chart GUI.

## License
Provided under the MIT License. See [LICENSE](LICENSE) for details.

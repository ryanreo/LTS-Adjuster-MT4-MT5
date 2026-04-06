//+------------------------------------------------------------------+
//|                                           LotSizeCalculator.mq5  |
//|                                      Copyright 2026, Antigravity |
//|                                              https://example.com |
//+------------------------------------------------------------------+
#property copyright "Antigravity EA"
#property link      "https://example.com"
#property version   "1.00"
#property strict

// Define cross-platform variables
#ifdef __MQL5__
#include <Trade\Trade.mqh>
CTrade trade;
#define ORDER_BUY ORDER_TYPE_BUY
#define ORDER_SELL ORDER_TYPE_SELL
#else
#define ORDER_BUY  OP_BUY
#define ORDER_SELL OP_SELL
#endif

//--- inputs ---
input double   RiskPercent = 10.0;    // Risk %
input double   DefaultSL_Pips = 10.0; // Default Stop Loss (pips)
input double   DefaultRR = 1.0;       // Default Reward Ratio (1.0 = 1:1)
input ulong    MagicNumber = 888111;  // Magic Number for Trades
input int      Slippage = 3;          // Slippage Limit
input color    PanelColor = clrBlack; // Panel Background Color
input color    TextColor = clrWhite;  // Text Color

//--- globals ---
double g_risk_percent;
double g_sl_price = 0;
double g_tp_price = 0;
bool   g_tp_is_auto = true;
double g_lot_size = 0;
string g_last_trade_status = "Status: Ready";

bool   g_warning_sl_zero = false;
bool   g_warning_min_lot = false;
bool   g_warning_max_lot = false;

//+------------------------------------------------------------------+
//| UI Object Abstractions                                           |
//+------------------------------------------------------------------+
void CreateLabel(string name, string text, int x, int y, int size, color txt_color, bool right_align=false) {
    ObjectCreate(0, name, OBJ_LABEL, 0, 0, 0);
    ObjectSetInteger(0, name, OBJPROP_CORNER, CORNER_RIGHT_UPPER);
    ObjectSetInteger(0, name, OBJPROP_XDISTANCE, x);
    ObjectSetInteger(0, name, OBJPROP_YDISTANCE, y);
    ObjectSetString(0, name, OBJPROP_TEXT, text);
    ObjectSetInteger(0, name, OBJPROP_FONTSIZE, size);
    ObjectSetString(0, name, OBJPROP_FONT, "Segoe UI");
    ObjectSetInteger(0, name, OBJPROP_COLOR, txt_color);
    ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
    ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
    if (right_align) ObjectSetInteger(0, name, OBJPROP_ANCHOR, ANCHOR_RIGHT_UPPER);
    else ObjectSetInteger(0, name, OBJPROP_ANCHOR, ANCHOR_LEFT_UPPER);
}

void CreateEdit(string name, string text, int x, int y, int w, int h, int size, color txt_color, color bg, bool readonly=false) {
    ObjectCreate(0, name, OBJ_EDIT, 0, 0, 0);
    ObjectSetInteger(0, name, OBJPROP_CORNER, CORNER_RIGHT_UPPER);
    ObjectSetInteger(0, name, OBJPROP_XDISTANCE, x);
    ObjectSetInteger(0, name, OBJPROP_YDISTANCE, y);
    ObjectSetInteger(0, name, OBJPROP_XSIZE, w);
    ObjectSetInteger(0, name, OBJPROP_YSIZE, h);
    ObjectSetString(0, name, OBJPROP_TEXT, text);
    ObjectSetInteger(0, name, OBJPROP_FONTSIZE, size);
    ObjectSetString(0, name, OBJPROP_FONT, "Trebuchet MS");
    ObjectSetInteger(0, name, OBJPROP_COLOR, txt_color);
    ObjectSetInteger(0, name, OBJPROP_BGCOLOR, bg);
    ObjectSetInteger(0, name, OBJPROP_BORDER_COLOR, C'50,50,50');
    ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
    ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
    ObjectSetInteger(0, name, OBJPROP_READONLY, readonly);
    ObjectSetInteger(0, name, OBJPROP_ALIGN, ALIGN_CENTER);
}

void CreateButton(string name, string text, int x, int y, int w, int h, int size, color txt_color, color bg) {
    ObjectCreate(0, name, OBJ_BUTTON, 0, 0, 0);
    ObjectSetInteger(0, name, OBJPROP_CORNER, CORNER_RIGHT_UPPER);
    ObjectSetInteger(0, name, OBJPROP_XDISTANCE, x);
    ObjectSetInteger(0, name, OBJPROP_YDISTANCE, y);
    ObjectSetInteger(0, name, OBJPROP_XSIZE, w);
    ObjectSetInteger(0, name, OBJPROP_YSIZE, h);
    ObjectSetString(0, name, OBJPROP_TEXT, text);
    ObjectSetInteger(0, name, OBJPROP_FONTSIZE, size);
    ObjectSetString(0, name, OBJPROP_FONT, "Segoe UI");
    ObjectSetInteger(0, name, OBJPROP_COLOR, txt_color);
    ObjectSetInteger(0, name, OBJPROP_BGCOLOR, bg);
    ObjectSetInteger(0, name, OBJPROP_BORDER_COLOR, C'40,40,40');
    ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
    ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
    ObjectSetInteger(0, name, OBJPROP_STATE, false);
}

void CreateBG(string name, int x, int y, int w, int h, color bg) {
    ObjectCreate(0, name, OBJ_RECTANGLE_LABEL, 0, 0, 0);
    ObjectSetInteger(0, name, OBJPROP_CORNER, CORNER_RIGHT_UPPER);
    ObjectSetInteger(0, name, OBJPROP_XDISTANCE, x);
    ObjectSetInteger(0, name, OBJPROP_YDISTANCE, y);
    ObjectSetInteger(0, name, OBJPROP_XSIZE, w);
    ObjectSetInteger(0, name, OBJPROP_YSIZE, h);
    ObjectSetInteger(0, name, OBJPROP_BGCOLOR, bg);
    ObjectSetInteger(0, name, OBJPROP_BORDER_TYPE, BORDER_FLAT);
    ObjectSetInteger(0, name, OBJPROP_COLOR, bg); // hide border
    ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
    ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
}

void CreateText(string name, string text, int x, int y, int w, int h, int size, color txt_color, ENUM_ALIGN_MODE align = ALIGN_CENTER) {
    ObjectCreate(0, name, OBJ_EDIT, 0, 0, 0);
    ObjectSetInteger(0, name, OBJPROP_CORNER, CORNER_RIGHT_UPPER);
    ObjectSetInteger(0, name, OBJPROP_XDISTANCE, x);
    ObjectSetInteger(0, name, OBJPROP_YDISTANCE, y);
    ObjectSetInteger(0, name, OBJPROP_XSIZE, w);
    ObjectSetInteger(0, name, OBJPROP_YSIZE, h);
    ObjectSetString(0, name, OBJPROP_TEXT, text);
    ObjectSetInteger(0, name, OBJPROP_FONTSIZE, size);
    ObjectSetString(0, name, OBJPROP_FONT, "Segoe UI");
    ObjectSetInteger(0, name, OBJPROP_COLOR, txt_color);
    ObjectSetInteger(0, name, OBJPROP_BGCOLOR, C'28,28,30'); // match panel bg
    ObjectSetInteger(0, name, OBJPROP_BORDER_COLOR, C'28,28,30'); // hide border
    ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
    ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
    ObjectSetInteger(0, name, OBJPROP_READONLY, true);
    ObjectSetInteger(0, name, OBJPROP_ALIGN, align);
}


//+------------------------------------------------------------------+
//| UI Builder                                                       |
//+------------------------------------------------------------------+
void BuildGUI() {
    int BASE_X = 290; // Left edge of panel from the right chart border
    int BASE_Y = 25;  // Top edge
    int W = 260;
    int H = 465; // Increased height to cover bottom elements!
    
    int VAL_X = BASE_X - W + 20; // text ends 20px padding from right edge
    int IN_X = BASE_X - 15;      // text begins 15px margin from left edge
    
    // Panel BG
    CreateBG("LSC_BG", BASE_X, BASE_Y, W, H, C'28,28,30');
    
    // Title
    CreateLabel("LSC_TITLE", "RISK MANAGER EA", IN_X, BASE_Y + 15, 11, C'70,180,250');
    
    int Y = BASE_Y + 45;
    
    // Account details
    CreateLabel("LSC_BAL_L", "Balance:", IN_X, Y, 10, C'160,160,160');
    CreateLabel("LSC_BAL_V", "$0.00", VAL_X, Y, 10, clrWhite, true);
    
    Y += 20;
    CreateLabel("LSC_EQ_L", "Equity:", IN_X, Y, 10, C'160,160,160');
    CreateLabel("LSC_EQ_V", "$0.00", VAL_X, Y, 10, C'200,200,200', true);
    
    // Separator line
    CreateLabel("LSC_SEP1", "--------------------------------------------------------", IN_X, Y + 20, 8, C'60,60,65');
    
    Y += 40; // Risk Row
    CreateLabel("LSC_RISK_L", "Risk %", IN_X, Y, 10, C'160,160,160');
    // Align Risk Box
    CreateButton("LSC_BTN_R_PLUS", "+", VAL_X + 25, Y - 3, 25, 20, 10, clrWhite, C'65,65,70');
    CreateEdit("LSC_INP_RISK", DoubleToString(g_risk_percent, 2), VAL_X + 75, Y - 3, 50, 20, 9, C'255,200,50', C'20,20,20');
    CreateButton("LSC_BTN_R_MIN", "-", VAL_X + 100, Y - 3, 25, 20, 10, clrWhite, C'65,65,70');
    
    Y += 25;
    CreateLabel("LSC_RAMT_L", "Risk Amount", IN_X, Y, 10, C'160,160,160');
    CreateLabel("LSC_RAMT_V", "$0.00", VAL_X, Y, 10, C'255,100,100', true);
    
    Y += 35;
    CreateLabel("LSC_SL_L", "Stop Loss (Price)", IN_X, Y, 10, C'160,160,160');
    int str_d = (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS);
    CreateEdit("LSC_INP_SL", DoubleToString(g_sl_price, str_d), VAL_X + 80, Y - 3, 80, 22, 10, clrWhite, C'20,20,20');
    
    Y += 30;
    CreateLabel("LSC_TP_L", "Take Profit (Price)", IN_X, Y, 10, C'160,160,160');
    CreateEdit("LSC_INP_TP", DoubleToString(g_tp_price, str_d), VAL_X + 80, Y - 3, 80, 22, 10, clrWhite, C'20,20,20');
    
    Y += 25;
    CreateLabel("LSC_RR", "RR -> 1:1.0", VAL_X, Y, 9, C'100,200,100', true);
    
    Y += 25;
    CreateLabel("LSC_PIP_L", "1 Lot Risk", IN_X, Y, 10, C'160,160,160');
    CreateLabel("LSC_PIP_V", "$0.00", VAL_X, Y, 10, clrWhite, true);
    
    Y += 30;
    CreateLabel("LSC_POT_LOSS", "-$0.00", IN_X, Y, 10, C'255,80,80');
    CreateLabel("LSC_POT_PROF", "+$0.00", VAL_X, Y, 10, C'80,255,80', true);
    
    Y += 20;
    CreateLabel("LSC_SEP2", "--------------------------------------------------------", IN_X, Y, 8, C'60,60,65');
    
    Y += 25; // Lot size
    // Use mathematically bounded text boxes instead of unstructured labels to prevent MT4 anchor overflows!
    CreateText("LSC_LOT_L", "CALCULATED LOT SIZE", 45, Y, 230, 20, 10, C'160,160,160', ALIGN_CENTER);
    
    Y += 20;
    CreateText("LSC_LOT_V", "0.00", 45, Y, 230, 42, 24, C'255,215,0', ALIGN_CENTER); // Bright Gold bounded box
    
    Y += 48;
    // Trade buttons perfectly filling the bottom
    CreateButton("LSC_BTN_SELL", "SELL NOW", VAL_X + 225, Y, 110, 35, 11, clrWhite, C'190,40,40');
    CreateButton("LSC_BTN_BUY", "BUY NOW", VAL_X + 110, Y, 110, 35, 11, clrWhite, C'40,160,80');
    
    Y += 45;
    CreateText("LSC_STATUS", "Ready", 45, Y, 230, 20, 9, C'150,150,150', ALIGN_CENTER); // Bounded status element
}

//+------------------------------------------------------------------+
//| Logic Updates                                                    |
//+------------------------------------------------------------------+
void UpdateCalculations() {
    double bal = AccountInfoDouble(ACCOUNT_BALANCE);
    double eq = AccountInfoDouble(ACCOUNT_EQUITY);
    
    ObjectSetString(0, "LSC_BAL_V", OBJPROP_TEXT, "$" + DoubleToString(bal, 2));
    ObjectSetString(0, "LSC_EQ_V", OBJPROP_TEXT, "$" + DoubleToString(eq, 2));
    
    double risk_amt = bal * (g_risk_percent / 100.0);
    ObjectSetString(0, "LSC_RAMT_V", OBJPROP_TEXT, "$" + DoubleToString(risk_amt, 2));
    
    g_sl_price = StringToDouble(ObjectGetString(0, "LSC_INP_SL", OBJPROP_TEXT));
    g_tp_price = StringToDouble(ObjectGetString(0, "LSC_INP_TP", OBJPROP_TEXT));
    
    double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
    double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
    int d = (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS);
    double pt = SymbolInfoDouble(_Symbol, SYMBOL_POINT);
    
    // Determine target execution side dynamically based on SL vs current price
    double current_price = (g_sl_price > bid) ? bid : ask; 
    double sl_dist_raw = MathAbs(current_price - g_sl_price);
    
    if (g_tp_is_auto && sl_dist_raw > 0) {
        if (g_sl_price > current_price) g_tp_price = current_price - (sl_dist_raw * DefaultRR);
        else g_tp_price = current_price + (sl_dist_raw * DefaultRR);
        ObjectSetString(0, "LSC_INP_TP", OBJPROP_TEXT, DoubleToString(g_tp_price, d));
    }
    
    double tp_dist_raw = MathAbs(g_tp_price - current_price);
    double rr = (sl_dist_raw > 0) ? (tp_dist_raw / sl_dist_raw) : 0;
    ObjectSetString(0, "LSC_RR", OBJPROP_TEXT, "RR -> 1:" + DoubleToString(rr, 1));
    
    double tick_size = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
    double tick_value = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE);
    
    double sl_ticks = (tick_size > 0 && sl_dist_raw > 0) ? (sl_dist_raw / tick_size) : 0;
    double loss_per_lot = sl_ticks * tick_value;
    
    double tp_ticks = (tick_size > 0 && tp_dist_raw > 0) ? (tp_dist_raw / tick_size) : 0;
    double profit_per_lot = tp_ticks * tick_value;
    
    g_warning_sl_zero = (sl_dist_raw < pt);
    g_warning_min_lot = false;
    g_warning_max_lot = false;
    
    if (loss_per_lot > 0) g_lot_size = risk_amt / loss_per_lot;
    else g_lot_size = 0;
    
    double min_vol = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
    double max_vol = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX);
    double step_vol = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);
    
    string lot_str = "";
    if (g_warning_sl_zero) {
        lot_str = "Set SL Price";
        ObjectSetInteger(0, "LSC_LOT_V", OBJPROP_COLOR, clrSilver);
    } else {
        double vol = MathFloor(g_lot_size / step_vol) * step_vol;
        if (vol < min_vol && g_lot_size > 0) {
            vol = min_vol;
            g_warning_min_lot = true;
        }
        if (vol > max_vol) {
            vol = max_vol;
            g_warning_max_lot = true;
        }
        
        int vol_digits = (step_vol == 0.01) ? 2 : ((step_vol == 0.1) ? 1 : 2);
        lot_str = DoubleToString(vol, vol_digits);
        g_lot_size = vol;
        
        if (g_warning_min_lot || g_warning_max_lot) ObjectSetInteger(0, "LSC_LOT_V", OBJPROP_COLOR, clrOrange);
        else ObjectSetInteger(0, "LSC_LOT_V", OBJPROP_COLOR, C'255,215,0');
    }
    ObjectSetString(0, "LSC_LOT_V", OBJPROP_TEXT, lot_str);
    
    double pot_loss = g_lot_size * loss_per_lot;
    double pot_prof = g_lot_size * profit_per_lot;
    
    ObjectSetString(0, "LSC_POT_LOSS", OBJPROP_TEXT, "-$" + DoubleToString(pot_loss, 2));
    ObjectSetString(0, "LSC_POT_PROF", OBJPROP_TEXT, "+$" + DoubleToString(pot_prof, 2));
    
    ObjectSetString(0, "LSC_PIP_V", OBJPROP_TEXT, "$" + DoubleToString(loss_per_lot, 2));
    
    string st = g_last_trade_status;
    color st_c = clrSilver;
    if (g_warning_sl_zero) { st = "Warning: Set Stop Loss > 0"; st_c = clrOrangeRed; }
    else if (g_warning_min_lot) { st = "Warning: Lot rounded UP to min size"; st_c = clrOrange; }
    else if (g_warning_max_lot) { st = "Warning: Lot capped at max size"; st_c = clrOrange; }
    else {
        if (StringFind(st, "Error") != -1) st_c = clrOrangeRed;
        else if (StringFind(st, "Filled") != -1) st_c = clrLimeGreen;
    }
    
    ObjectSetString(0, "LSC_STATUS", OBJPROP_TEXT, st);
    ObjectSetInteger(0, "LSC_STATUS", OBJPROP_COLOR, st_c);
    
    ChartRedraw();
}

//+------------------------------------------------------------------+
//| Trade Execution                                                  |
//+------------------------------------------------------------------+
void ExecuteTrade(int type) {
    if (g_warning_sl_zero) {
        g_last_trade_status = "Error: Set valid SL Price first";
        UpdateCalculations();
        return;
    }
    if (g_lot_size <= 0) {
        g_last_trade_status = "Error: Invalid Lot Size";
        UpdateCalculations();
        return;
    }
    
    double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
    double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
    int d = (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS);
    
    double sl_price = NormalizeDouble(g_sl_price, d);
    double tp_price = (g_tp_price > 0 && MathAbs(g_tp_price - bid) > 0.0) ? NormalizeDouble(g_tp_price, d) : 0;
    double vol = g_lot_size; 
    
    // Safety check - user might click buy when SL is above asking price!
    if (type == ORDER_BUY && sl_price >= ask) { g_last_trade_status = "Error: SL must be below Ask"; UpdateCalculations(); return; }
    if (type == ORDER_SELL && sl_price <= bid) { g_last_trade_status = "Error: SL must be above Bid"; UpdateCalculations(); return; }
    
    #ifdef __MQL5__
       trade.SetExpertMagicNumber(MagicNumber);
       trade.SetDeviationInPoints(Slippage);
       
       if (type == ORDER_TYPE_BUY) {
           if (!trade.Buy(vol, _Symbol, ask, sl_price, tp_price, "LSC")) {
               g_last_trade_status = "Error: " + IntegerToString(trade.ResultRetcode());
           } else {
               g_last_trade_status = "Filled BUY " + DoubleToString(vol, 2) + " Lots";
           }
       } else {
           if (!trade.Sell(vol, _Symbol, bid, sl_price, tp_price, "LSC")) {
               g_last_trade_status = "Error: " + IntegerToString(trade.ResultRetcode());
           } else {
               g_last_trade_status = "Filled SELL " + DoubleToString(vol, 2) + " Lots";
           }
       }
    #else
       RefreshRates();
       bid = Bid;
       ask = Ask;
       if (type == OP_BUY) {
           int ticket = OrderSend(_Symbol, OP_BUY, vol, ask, Slippage, sl_price, tp_price, "LSC", (int)MagicNumber, 0, clrSeaGreen);
           if (ticket < 0) g_last_trade_status = "Error: " + IntegerToString(GetLastError());
           else g_last_trade_status = "Filled BUY " + DoubleToString(vol, 2) + " Lots";
       } else {
           int ticket = OrderSend(_Symbol, OP_SELL, vol, bid, Slippage, sl_price, tp_price, "LSC", (int)MagicNumber, 0, clrIndianRed);
           if (ticket < 0) g_last_trade_status = "Error: " + IntegerToString(GetLastError());
           else g_last_trade_status = "Filled SELL " + DoubleToString(vol, 2) + " Lots";
       }
    #endif
    
    UpdateCalculations();
}

void DeleteUI() {
    int total = ObjectsTotal(0);
    for(int i = total - 1; i >= 0; i--) {
        string name = ObjectName(0, i);
        if(StringFind(name, "LSC_") == 0) {
            ObjectDelete(0, name);
        }
    }
}

//+------------------------------------------------------------------+
//| Standard MT Methods                                              |
//+------------------------------------------------------------------+
int OnInit() {
    g_risk_percent = RiskPercent;
    
    // Provide a smart default SL price slightly below Ask price
    double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
    double pt = SymbolInfoDouble(_Symbol, SYMBOL_POINT);
    g_sl_price = ask - (DefaultSL_Pips * pt * 10);
    g_tp_price = ask + (DefaultSL_Pips * DefaultRR * pt * 10);
    
    DeleteUI(); // Clean potential leftovers
    BuildGUI();
    UpdateCalculations();
    EventSetMillisecondTimer(200); // 5Hz UI update
    return(INIT_SUCCEEDED);
}

void OnDeinit(const int reason) {
    EventKillTimer();
    DeleteUI();
}

void OnTick() {
    UpdateCalculations();
}

void OnTimer() {
    UpdateCalculations();
}

void OnChartEvent(const int id, const long &lparam, const double &dparam, const string &sparam) {
    if (id == CHARTEVENT_OBJECT_CLICK) {
        if (sparam == "LSC_BTN_BUY") ExecuteTrade(ORDER_BUY);
        else if (sparam == "LSC_BTN_SELL") ExecuteTrade(ORDER_SELL);
        else if (sparam == "LSC_BTN_R_PLUS") {
             g_risk_percent += 0.5;
             ObjectSetString(0, "LSC_INP_RISK", OBJPROP_TEXT, DoubleToString(g_risk_percent, 2));
        }
        else if (sparam == "LSC_BTN_R_MIN") {
             g_risk_percent -= 0.5;
             if (g_risk_percent < 0.1) g_risk_percent = 0.1;
             ObjectSetString(0, "LSC_INP_RISK", OBJPROP_TEXT, DoubleToString(g_risk_percent, 2));
        }
        if (StringFind(sparam, "LSC_BTN") != -1) {
             ObjectSetInteger(0, sparam, OBJPROP_STATE, false);
        }
        UpdateCalculations();
    }
    
    if (id == CHARTEVENT_OBJECT_ENDEDIT) {
        int d = (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS);
        if (sparam == "LSC_INP_RISK") {
             g_risk_percent = StringToDouble(ObjectGetString(0, "LSC_INP_RISK", OBJPROP_TEXT));
             if (g_risk_percent < 0.1) g_risk_percent = 0.1;
             ObjectSetString(0, "LSC_INP_RISK", OBJPROP_TEXT, DoubleToString(g_risk_percent, 2));
        }
        else if (sparam == "LSC_INP_SL") {
             g_sl_price = StringToDouble(ObjectGetString(0, "LSC_INP_SL", OBJPROP_TEXT));
             if (g_sl_price < 0) g_sl_price = 0;
             ObjectSetString(0, "LSC_INP_SL", OBJPROP_TEXT, DoubleToString(g_sl_price, d));
             
             if (g_tp_is_auto) {
                 // The UpdateCalculations logic automatically handles auto-TP based on sl_dist
             }
        }
        else if (sparam == "LSC_INP_TP") {
             g_tp_price = StringToDouble(ObjectGetString(0, "LSC_INP_TP", OBJPROP_TEXT));
             if (g_tp_price < 0) g_tp_price = 0;
             ObjectSetString(0, "LSC_INP_TP", OBJPROP_TEXT, DoubleToString(g_tp_price, d));
             g_tp_is_auto = false; // User broke the auto-link
        }
        UpdateCalculations();
    }
}
//+------------------------------------------------------------------+

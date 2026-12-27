
//+------------------------------------------------------------------+
//|             SOMAL AI TRADER PRO V5 - DEMO ONLY                   |
//|             XM / MetaTrader 5                                    |
//+------------------------------------------------------------------+
#property version "1.00"
#property description "Educational EMA RSI ATR demo trading EA"

#include <Trade/Trade.mqh>

CTrade trade;

// Trading settings
input double LotSize       = 0.01;
input int    EMA_Period    = 50;
input int    RSI_Period    = 14;
input int    ATR_Period    = 14;
input double Stop_ATR      = 2.0;
input double Target_ATR    = 3.0;
input int    MaxSpread     = 30;
input ulong  MagicNumber   = 505014;

int emaHandle;
int rsiHandle;
int atrHandle;

datetime lastBar = 0;

//+------------------------------------------------------------------+
int OnInit()
{
   // Hard block: demo accounts only
   if(AccountInfoInteger(ACCOUNT_TRADE_MODE) != ACCOUNT_TRADE_MODE_DEMO)
   {
      Print("STOP: SOMAL AI TRADER PRO is DEMO ONLY.");
      return INIT_FAILED;
   }

   if(_Period != PERIOD_M15)
   {
      Print("Please attach EA to M15 chart.");
      return INIT_FAILED;
   }

   emaHandle = iMA(_Symbol, PERIOD_M15, EMA_Period,
                   0, MODE_EMA, PRICE_CLOSE);

   rsiHandle = iRSI(_Symbol, PERIOD_M15,
                    RSI_Period, PRICE_CLOSE);

   atrHandle = iATR(_Symbol, PERIOD_M15, ATR_Period);

   if(emaHandle == INVALID_HANDLE ||
      rsiHandle == INVALID_HANDLE ||
      atrHandle == INVALID_HANDLE)
      return INIT_FAILED;

   trade.SetExpertMagicNumber(MagicNumber);
   trade.SetDeviationInPoints(10);

   Print("SOMAL AI TRADER PRO V5 started in DEMO mode.");

   return INIT_SUCCEEDED;
}

//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
   IndicatorRelease(emaHandle);
   IndicatorRelease(rsiHandle);
   IndicatorRelease(atrHandle);
}

//+------------------------------------------------------------------+
void OnTick()
{
   // Only process once per new M15 candle
   datetime barTime = iTime(_Symbol, PERIOD_M15, 0);

   if(barTime == lastBar)
      return;

   lastBar = barTime;

   // Check spread
   MqlTick tick;

   if(!SymbolInfoTick(_Symbol, tick))
      return;

   double spread = (tick.ask - tick.bid) / _Point;

   if(spread > MaxSpread)
      return;

   // Only one position for this symbol and EA
   if(PositionSelect(_Symbol))
   {
      if((ulong)PositionGetInteger(POSITION_MAGIC) == MagicNumber)
         return;
   }

   double ema[2], rsi[2], atr[2];

   ArraySetAsSeries(ema, true);
   ArraySetAsSeries(rsi, true);
   ArraySetAsSeries(atr, true);

   if(CopyBuffer(emaHandle, 0, 1, 2, ema) < 2) return;
   if(CopyBuffer(rsiHandle, 0, 1, 2, rsi) < 2) return;
   if(CopyBuffer(atrHandle, 0, 1, 2, atr) < 2) return;

   double closePrice = iClose(_Symbol, PERIOD_M15, 1);

   if(atr[0] <= 0)
      return;

   double slDistance = atr[0] * Stop_ATR;
   double tpDistance = atr[0] * Target_ATR;

   // BUY condition
   if(closePrice > ema[0] && rsi[0] > 55 && rsi[0] < 70)
   {
      double sl = NormalizeDouble(tick.ask - slDistance, _Digits);
      double tp = NormalizeDouble(tick.ask + tpDistance, _Digits);

      trade.Buy(LotSize, _Symbol, 0, sl, tp,
                "Somal V5 Demo Buy");
   }

   // SELL condition
   else if(closePrice < ema[0] && rsi[0] < 45 && rsi[0] > 30)
   {
      double sl = NormalizeDouble(tick.bid + slDistance, _Digits);
      double tp = NormalizeDouble(tick.bid - tpDistance, _Digits);

      trade.Sell(LotSize, _Symbol, 0, sl, tp,
                 "Somal V5 Demo Sell");
   }
}
//+------------------------------------------------------------------+

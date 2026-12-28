with Euforia_1984.RNG;

package Euforia_1984.Logic with SPARK_Mode => On is
   Max_Resource : constant Long_Integer := 100_000_000;
   Quantity_Base : constant Long_Integer := 1_000_000;

   Initial_Population : constant Long_Integer := 100;
   Initial_Land : constant Long_Integer := 1_500;
   Initial_Grain : constant Long_Integer := 5_000;
   Initial_Year : constant Long_Integer := 1;
   Initial_Unrest : constant Long_Integer := 0;

   Food_Per_Person : constant Long_Integer := 40;
   Seeding_Per_Acre : constant Long_Integer := 1;
   Max_Acres_Per_Person : constant Long_Integer := 10;

   Min_Land_Price : constant Long_Integer := 23;
   Max_Land_Price : constant Long_Integer := 30;
   Min_Adjusted_Land_Price : constant Long_Integer := 21;

   Deposition_Threshold : constant Long_Integer := 85;
   Execution_Threshold : constant Long_Integer := 100;
   Emigration_Threshold : constant Long_Integer := 1;
   War_Min_Population : constant Long_Integer := 2;
   Max_Weight_Scaled : constant Long_Integer := 50 * Quantity_Base + 1;

   type War_Phase_Kind is
     (War_Not_Ready,
      War_Skipped,
      War_No_Threat,
      War_Threat);

   type War_Result_Kind is
     (War_None,
      War_Peace,
      War_Victory,
      War_Defeat);

   type Ending_Kind is
     (In_Progress,
      Emigrated,
      Deposed,
      Executed,
      Mercenaries_Seized_Power);

   type Game_State is record
      Year : Long_Integer := Initial_Year;
      Population : Long_Integer := Initial_Population;
      Land : Long_Integer := Initial_Land;
      Grain : Long_Integer := Initial_Grain;
      Unrest : Long_Integer := Initial_Unrest;
      Unrest_Delta : Long_Integer := 0;
      Rating : Long_Integer := Deposition_Threshold;
      Land_Price : Long_Integer := Min_Land_Price;

      Locust_Timer : Long_Integer := 0;
      Seeded_Acres : Long_Integer := 0;
      Labor_Base : Long_Integer := 0;
      Food_Allocated : Long_Integer := 0;
      Mercenaries_Hired : Long_Integer := 0;

      War_Phase : War_Phase_Kind := War_Not_Ready;
      War_Result : War_Result_Kind := War_None;
      War_Eligible : Boolean := False;
      War_W1 : Long_Integer := 0;
      War_Weight : Long_Integer := 0;
      War_Wage : Long_Integer := 0;
      War_N1 : Long_Integer := 0;
      Mercenary_Robbery : Boolean := False;

      Births : Long_Integer := 0;
      Old_Age_Deaths : Long_Integer := 0;
      Famine_Deaths : Long_Integer := 0;
      Disease_Deaths : Long_Integer := 0;
      War_Deaths : Long_Integer := 0;
      Robbery_Deaths : Long_Integer := 0;
      Land_Bought : Long_Integer := 0;
      Land_Sold : Long_Integer := 0;
      Land_War_Change : Long_Integer := 0;
      Grain_Land_Paid : Long_Integer := 0;
      Grain_Land_Received : Long_Integer := 0;
      Harvest_Yield : Long_Integer := 0;
      Harvest_Amount : Long_Integer := 0;
      Locust_Occurred : Boolean := False;
      Food_Used : Long_Integer := 0;
      Seed_Used : Long_Integer := 0;
      Rats_Loss : Long_Integer := 0;
      Mercenary_Payment : Long_Integer := 0;
      Grain_War_Change : Long_Integer := 0;
      Grain_Robbery_Loss : Long_Integer := 0;

      Ending : Ending_Kind := In_Progress;
      Random : RNG.Generator;
   end record;

   function Invariant (State : Game_State) return Boolean is
     (State.Year >= 1
      and then State.Year <= Max_Resource
      and then State.Population >= 0
      and then State.Population <= Max_Resource
      and then State.Land >= 0
      and then State.Land <= Max_Resource
      and then State.Grain >= 0
      and then State.Grain <= Max_Resource
      and then State.Unrest >= 0
      and then State.Unrest_Delta >= -Max_Resource
      and then State.Unrest_Delta <= Max_Resource
      and then State.Land_Price >= Min_Adjusted_Land_Price
      and then State.Land_Price <= Max_Land_Price
      and then State.Locust_Timer >= 0
      and then State.Locust_Timer <= 10_499
      and then State.Seeded_Acres >= 0
      and then State.Seeded_Acres <= Max_Resource
      and then State.Labor_Base >= 0
      and then State.Labor_Base <= Max_Resource
      and then State.Food_Allocated >= 0
      and then State.Food_Allocated <= Max_Resource
      and then State.Mercenaries_Hired >= 0
      and then State.Mercenaries_Hired <= Max_Resource
      and then State.War_W1 >= 0
      and then State.War_Weight >= 0
      and then State.War_Weight <= Max_Weight_Scaled
      and then State.War_Wage >= 0
      and then State.War_Wage <= Max_Resource
      and then State.War_N1 >= 0
      and then State.Births >= 0
      and then State.Old_Age_Deaths >= 0
      and then State.Famine_Deaths >= 0
      and then State.Disease_Deaths >= 0
      and then State.War_Deaths >= 0
      and then State.Robbery_Deaths >= 0
      and then State.Land_Bought >= 0
      and then State.Land_Sold >= 0
      and then State.Land_War_Change >= -Max_Resource
      and then State.Land_War_Change <= Max_Resource
      and then State.Grain_Land_Paid >= 0
      and then State.Grain_Land_Received >= 0
      and then State.Harvest_Yield >= 0
      and then State.Harvest_Amount >= 0
      and then State.Food_Used >= 0
      and then State.Seed_Used >= 0
      and then State.Rats_Loss >= 0
      and then State.Mercenary_Payment >= 0
      and then State.Grain_War_Change >= -Max_Resource
      and then State.Grain_War_Change <= Max_Resource
      and then State.Grain_Robbery_Loss >= 0
      and then RNG.Invariant (State.Random));

   procedure Initialize (State : out Game_State; Seed : Long_Integer)
     with Pre  => RNG.Is_Valid_Seed (Seed),
          Post => Invariant (State)
                  and then State.Year = Initial_Year
                  and then State.Population = Initial_Population
                  and then State.Land = Initial_Land
                  and then State.Grain = Initial_Grain
                  and then State.Unrest = Initial_Unrest
                  and then State.Ending = In_Progress;

   procedure Generate_Land_Price (State : in out Game_State)
     with Pre  => Invariant (State),
          Post => Invariant (State)
                  and then State.Land_Price >= Min_Land_Price
                  and then State.Land_Price <= Max_Land_Price;

   function Max_Buy_Land
     (State : Game_State;
      Price : Long_Integer) return Long_Integer
     with Pre => Invariant (State)
                 and then Price >= Min_Adjusted_Land_Price
                 and then Price <= Max_Land_Price;

   function Can_Buy_Land
     (State    : Game_State;
      Price    : Long_Integer;
      Quantity : Long_Integer) return Boolean
     with Pre => Invariant (State)
                 and then Price >= Min_Adjusted_Land_Price
                 and then Price <= Max_Land_Price;

   procedure Buy_Land
     (State    : in out Game_State;
      Price    : Long_Integer;
      Quantity : Long_Integer)
     with Pre  => Invariant (State)
                  and then Price >= Min_Adjusted_Land_Price
                  and then Price <= Max_Land_Price
                  and then Can_Buy_Land (State, Price, Quantity),
          Post => Invariant (State);

   function Adjusted_Sell_Price
     (State       : Game_State;
      Price       : Long_Integer;
      Quantity    : Long_Integer) return Long_Integer
     with Pre => Invariant (State)
                 and then Price >= Min_Land_Price
                 and then Price <= Max_Land_Price
                 and then Quantity >= 0
                 and then Quantity <= State.Land;

   function Can_Sell_Land
     (State    : Game_State;
      Quantity : Long_Integer) return Boolean
     with Pre => Invariant (State);

   procedure Sell_Land
     (State            : in out Game_State;
      Price            : Long_Integer;
      Quantity         : Long_Integer;
      Adjusted_Price   : out Long_Integer)
     with Pre  => Invariant (State)
                  and then Price >= Min_Land_Price
                  and then Price <= Max_Land_Price
                  and then Can_Sell_Land (State, Quantity)
                  and then Quantity > 0,
          Post => Invariant (State)
                  and then Adjusted_Price >= Min_Adjusted_Land_Price
                  and then Adjusted_Price <= Price;

   function Max_Seeded_Acres (State : Game_State) return Long_Integer
     with Pre => Invariant (State);

   function Can_Seed
     (State  : Game_State;
      Amount : Long_Integer) return Boolean
     with Pre => Invariant (State);

   procedure Allocate_Seed
     (State       : in out Game_State;
      Amount      : Long_Integer;
      Labor_Base  : out Long_Integer)
     with Pre  => Invariant (State)
                  and then Can_Seed (State, Amount),
          Post => Invariant (State)
                  and then Labor_Base >= 0
                  and then Labor_Base <= Max_Resource;

   procedure Allocate_Food
     (State  : in out Game_State;
      Amount : Long_Integer)
     with Pre  => Invariant (State)
                  and then Amount >= 0
                  and then Amount <= State.Grain,
          Post => Invariant (State)
                  and then State.Food_Allocated = Amount
                  and then State.Food_Used = Amount;

   procedure Resolve_Feeding (State : in out Game_State)
     with Pre  => Invariant (State),
          Post => Invariant (State);

   procedure Process_Harvest_And_Rats (State : in out Game_State)
     with Pre  => Invariant (State),
          Post => Invariant (State);

   procedure Process_Epidemics_And_Population
     (State    : in out Game_State;
      Eligible : Boolean)
     with Pre  => Invariant (State),
          Post => Invariant (State);

   procedure Begin_War_Phase (State : in out Game_State)
     with Pre  => Invariant (State),
          Post => Invariant (State);

   function Mobilization_Available (State : Game_State) return Boolean
     with Pre => Invariant (State);

   procedure Resolve_War_Phase
     (State       : in out Game_State;
      Mobilize    : Boolean;
      Mercenaries : Long_Integer)
     with Pre  => Invariant (State)
                  and then State.War_Phase = War_Threat
                  and then State.Land >= 1
                  and then Mercenaries >= 0
                  and then Mercenaries <= Max_Resource,
          Post => Invariant (State);

   function Evaluate_Ending (State : Game_State) return Ending_Kind
     with Pre => Invariant (State);

   procedure Finish_Year (State : in out Game_State)
     with Pre  => Invariant (State),
          Post => Invariant (State);

   procedure Advance_Year (State : in out Game_State)
     with Pre  => Invariant (State)
                  and then State.Ending = In_Progress
                  and then State.Year < Max_Resource,
          Post => Invariant (State)
                  and then State.Ending = In_Progress;

   function Rating (State : Game_State) return Long_Integer is
     (Deposition_Threshold - State.Unrest);
end Euforia_1984.Logic;

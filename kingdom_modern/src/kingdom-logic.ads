package Kingdom.Logic with SPARK_Mode => On is

   -- Input and state bounds.  All quantities are held in Long_Integer;
   -- these bounds are wide enough for a full ten-year game.
   Max_Input          : constant Long_Integer := 1_000_000_000;
   Max_Quantity       : constant Long_Integer := 1_000_000_000_000_000;
   Term_Years         : constant Long_Integer := 10;
   Food_Per_Person    : constant Long_Integer := 20;
   Seed_Divisor       : constant Long_Integer := 2;
   Acres_Per_Person   : constant Long_Integer := 10;
   Min_Land_Price     : constant Long_Integer := 17;
   Max_Land_Price     : constant Long_Integer := 26;
   Min_Yield          : constant Long_Integer := 1;
   Max_Yield          : constant Long_Integer := 5;
   Plague_Percent     : constant Long_Integer := 15;
   Impeach_Percent    : constant Long_Integer := 45;
   Rng_Modulus        : constant Long_Integer := 2_147_483_647;
   Rng_Multiplier     : constant Long_Integer := 16_807;
   Initial_Seed       : constant Long_Integer := 12_345;
   Initial_Population : constant Long_Integer := 100;
   Initial_Grain      : constant Long_Integer := 2_800;
   Initial_Land       : constant Long_Integer := 1_000;
   Initial_Yield      : constant Long_Integer := 3;
   Initial_Rats       : constant Long_Integer := 200;
   Initial_Immigrants : constant Long_Integer := 5;

   type Outcome_Kind is (Playing, Completed, Impeached);

   type Game_State is record
      Year            : Long_Integer;
      Years_Played    : Long_Integer;
      Population      : Long_Integer;
      Population_Ref  : Long_Integer;
      Grain           : Long_Integer;
      Land            : Long_Integer;
      Yield           : Long_Integer;
      Rats_Ate        : Long_Integer;
      Land_Price      : Long_Integer;
      Starved         : Long_Integer;
      Immigrants      : Long_Integer;
      Plague_Deaths   : Long_Integer;
      Plague_Struck   : Boolean;
      Total_Starved   : Long_Integer;
      Starvation_Sum  : Long_Integer;
      Seed            : Long_Integer;
      Outcome         : Outcome_Kind;
   end record;

   function Invariant (State : Game_State) return Boolean is
     (State.Year >= 1 and then State.Year <= Term_Years
      and then State.Years_Played >= 0
      and then State.Years_Played <= Term_Years
      and then State.Population >= 0
      and then State.Population <= Max_Quantity
      and then State.Population_Ref >= 0
      and then State.Population_Ref <= Max_Quantity
      and then State.Grain >= 0
      and then State.Grain <= Max_Quantity
      and then State.Land >= 0
      and then State.Land <= Max_Quantity
      and then State.Yield >= 0
      and then State.Yield <= Max_Quantity
      and then State.Rats_Ate >= 0
      and then State.Rats_Ate <= Max_Quantity
      and then State.Land_Price >= Min_Land_Price
      and then State.Land_Price <= Max_Land_Price
      and then State.Starved >= 0
      and then State.Starved <= Max_Quantity
      and then State.Immigrants >= 0
      and then State.Immigrants <= Max_Quantity
      and then State.Plague_Deaths >= 0
      and then State.Plague_Deaths <= Max_Quantity
      and then State.Total_Starved >= 0
      and then State.Total_Starved <= Max_Quantity
      and then State.Starvation_Sum >= 0
      and then State.Starvation_Sum <= Max_Quantity
      and then State.Seed >= 1
      and then State.Seed < Rng_Modulus);

   function Is_Finished (State : Game_State) return Boolean is
     (State.Outcome /= Playing);

   function Can_Afford_Land
     (State : Game_State; Amount : Long_Integer) return Boolean
   is
     (Amount >= 0
      and then Amount <= Max_Input
      and then State.Land_Price > 0
      and then Amount <= State.Grain / State.Land_Price);

   function Has_Enough_Land
     (State : Game_State; Amount : Long_Integer) return Boolean
   is
     (Amount >= 0
      and then Amount <= Max_Input
      and then Amount <= State.Land);

   function Has_Enough_Grain
     (State : Game_State; Amount : Long_Integer) return Boolean
   is
     (Amount >= 0
      and then Amount <= Max_Quantity
      and then Amount <= State.Grain);

   function Has_Enough_People
     (State : Game_State; Amount : Long_Integer) return Boolean
   is
     (Amount >= 0
      and then Amount <= Max_Input
      and then Amount <= Acres_Per_Person * State.Population);

   procedure Initialize (State : out Game_State)
     with Post =>
       Invariant (State)
       and then State.Year = 1
       and then State.Years_Played = 0
       and then State.Population = Initial_Population
       and then State.Population_Ref = Initial_Population
       and then State.Grain = Initial_Grain
       and then State.Land = Initial_Land
       and then State.Yield = Initial_Yield
       and then State.Rats_Ate = Initial_Rats
       and then State.Land_Price = Min_Land_Price
       and then State.Starved = 0
       and then State.Immigrants = Initial_Immigrants
       and then State.Plague_Deaths = 0
       and then not State.Plague_Struck
       and then State.Total_Starved = 0
       and then State.Starvation_Sum = 0
       and then State.Seed = Initial_Seed
       and then State.Outcome = Playing;

   procedure Prepare_Land_Price (State : in out Game_State)
     with Pre =>
       Invariant (State)
       and then not Is_Finished (State),
          Post =>
            Invariant (State)
            and then State.Land_Price >= Min_Land_Price
            and then State.Land_Price <= Max_Land_Price
            and then State.Land = State.Land'Old
            and then State.Grain = State.Grain'Old
            and then State.Population = State.Population'Old;

   procedure Buy_Land (State : in out Game_State; Amount : Long_Integer)
     with Pre =>
       Invariant (State)
       and then not Is_Finished (State)
       and then Can_Afford_Land (State, Amount),
          Post =>
            Invariant (State)
            and then State.Year = State.Year'Old
            and then State.Land = State.Land'Old + Amount
            and then State.Grain =
              State.Grain'Old - Amount * State.Land_Price'Old
            and then State.Land_Price = State.Land_Price'Old
            and then State.Population = State.Population'Old
            and then State.Outcome = State.Outcome'Old;

   procedure Sell_Land (State : in out Game_State; Amount : Long_Integer)
     with Pre =>
       Invariant (State)
       and then not Is_Finished (State)
       and then Has_Enough_Land (State, Amount),
          Post =>
            Invariant (State)
            and then State.Year = State.Year'Old
            and then State.Land = State.Land'Old - Amount
            and then State.Grain =
              State.Grain'Old + Amount * State.Land_Price'Old
            and then State.Land_Price = State.Land_Price'Old
            and then State.Population = State.Population'Old
            and then State.Outcome = State.Outcome'Old;

   procedure Feed_People (State : in out Game_State; Amount : Long_Integer)
     with Pre =>
       Invariant (State)
       and then not Is_Finished (State)
       and then Amount >= 0
       and then Has_Enough_Grain (State, Amount),
          Post =>
            Invariant (State)
            and then State.Year = State.Year'Old
            and then State.Grain = State.Grain'Old - Amount
            and then State.Population = State.Population'Old
            and then State.Population_Ref = State.Population'Old
            and then State.Starved =
              (if Amount / Food_Per_Person >= State.Population'Old
               then 0
               else State.Population'Old - Amount / Food_Per_Person)
            and then State.Outcome = State.Outcome'Old;

   procedure Plant_Seeds (State : in out Game_State; Amount : Long_Integer)
     with Pre =>
       Invariant (State)
       and then not Is_Finished (State)
       and then Has_Enough_Land (State, Amount)
       and then Has_Enough_Grain (State, Amount / Seed_Divisor)
       and then Has_Enough_People (State, Amount),
          Post =>
            Invariant (State)
            and then State.Land = State.Land'Old
            and then State.Population = State.Population'Old
            and then State.Grain =
              State.Grain'Old - Amount / Seed_Divisor
              - State.Rats_Ate + Amount * State.Yield
            and then State.Yield in Min_Yield .. Max_Yield
            and then State.Rats_Ate >= 0
            and then State.Outcome = State.Outcome'Old;

   procedure Process_Events (State : in out Game_State)
     with Pre =>
       Invariant (State)
       and then not Is_Finished (State)
       and then State.Population = State.Population_Ref,
          Post =>
            Invariant (State)
            and then State.Years_Played = State.Years_Played'Old + 1
            and then State.Total_Starved =
              State.Total_Starved'Old + State.Starved'Old
            and then State.Starvation_Sum =
              State.Starvation_Sum'Old
              + (if State.Population_Ref'Old > 0
                 then (100 * State.Starved'Old) / State.Population_Ref'Old
                 else 0)
            and then
              (if 100 * State.Starved'Old >
                     Impeach_Percent * State.Population_Ref'Old
               then State.Outcome = Impeached
                 and then State.Year = State.Year'Old
               elsif State.Year'Old >= Term_Years
               then State.Outcome = Completed
                 and then State.Year = State.Year'Old
               else State.Outcome = Playing
                 and then State.Year = State.Year'Old + 1);

   function Average_Starvation (State : Game_State) return Long_Integer
     with Pre => Invariant (State);

   function Land_Per_Person (State : Game_State) return Long_Integer
     with Pre => Invariant (State);

end Kingdom.Logic;

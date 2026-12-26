package Kingdom_Logic is

   -- Indicates that standard input ended while the program expected input.
   End_Of_Input : exception;

   type Game_State is limited private;

   procedure Initialize (State : in out Game_State);

   function Ask_For_Instructions return Boolean;
   procedure Show_Instructions;

   procedure Show_Status (State : in Game_State);
   procedure Buy_Land (State : in out Game_State; Bought : out Boolean);
   procedure Sell_Land (State : in out Game_State);
   procedure Feed_People (State : in out Game_State);
   procedure Plant_Seeds (State : in out Game_State);
   procedure Process_Events (State : in out Game_State);

   function Is_Finished (State : in Game_State) return Boolean;
   procedure Show_Final_Report (State : in Game_State);

   -- Pure rule helpers exposed for unit testing and reused by the game.
   package Rules is
      procedure Advance_Random (Seed : in out Long_Integer);

      procedure Random_Range
        (Seed  : in out Long_Integer;
         Low   : Long_Integer;
         High  : Long_Integer;
         Value : out Long_Integer);

      function Seed_Needed (Amount : Long_Integer) return Long_Integer;

      function Can_Afford
        (Grain  : Long_Integer;
         Price  : Long_Integer;
         Amount : Long_Integer) return Boolean;

      function Can_Tend
        (Population : Long_Integer;
         Amount     : Long_Integer) return Boolean;

      function Starved_After_Feeding
        (Population  : Long_Integer;
         Feed_Amount : Long_Integer) return Long_Integer;

      function Rats_Eaten
        (Grain    : Long_Integer;
         Rat_Roll : Long_Integer) return Long_Integer;

      function Year_Percent
        (Starved        : Long_Integer;
         Population_Ref : Long_Integer) return Long_Integer;

      function Is_Impeached
        (Starved        : Long_Integer;
         Population_Ref : Long_Integer) return Boolean;

      function Immigrants_For
        (Roll           : Long_Integer;
         Land           : Long_Integer;
         Grain          : Long_Integer;
         Population_Ref : Long_Integer) return Long_Integer;

      function Plague_Survivors
        (Population : Long_Integer) return Long_Integer;

      function Plague_Deaths
        (Population : Long_Integer) return Long_Integer;

      function Average_Starvation
        (Starvation_Sum : Long_Integer;
         Years_Played   : Long_Integer) return Long_Integer;

      function Land_Per_Person
        (Land       : Long_Integer;
         Population : Long_Integer) return Long_Integer;
   end Rules;

private

   type Outcome_Kind is (Playing, Completed, Impeached);

   type Game_State is record
      Year            : Integer;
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
      Total_Starved   : Long_Integer;
      Starvation_Sum  : Long_Integer;
      Seed            : Long_Integer;
      Outcome         : Outcome_Kind;
   end record;

end Kingdom_Logic;

package body Kingdom.Logic with SPARK_Mode => On is

   procedure Next_Random
     (State : in out Game_State;
      Low   : Long_Integer;
      High  : Long_Integer;
      Value : out Long_Integer)
     with Pre =>
       Invariant (State)
       and then Low >= 0
       and then High >= Low
       and then High - Low <= 100,
          Post =>
            Invariant (State)
            and then Value >= Low
            and then Value <= High
   is
      Span : constant Long_Integer := High - Low + 1;
   begin
      State.Seed := (Rng_Multiplier * State.Seed) mod Rng_Modulus;
      Value := Low + (State.Seed * Span) / Rng_Modulus;
   end Next_Random;

   procedure Initialize (State : out Game_State) is
   begin
      State.Year := 1;
      State.Years_Played := 0;
      State.Population := Initial_Population;
      State.Population_Ref := Initial_Population;
      State.Grain := Initial_Grain;
      State.Land := Initial_Land;
      State.Yield := Initial_Yield;
      State.Rats_Ate := Initial_Rats;
      State.Land_Price := Min_Land_Price;
      State.Starved := 0;
      State.Immigrants := Initial_Immigrants;
      State.Plague_Deaths := 0;
      State.Plague_Struck := False;
      State.Total_Starved := 0;
      State.Starvation_Sum := 0;
      State.Seed := Initial_Seed;
      State.Outcome := Playing;
   end Initialize;

   procedure Prepare_Land_Price (State : in out Game_State) is
      Price : Long_Integer := 0;
   begin
      Next_Random (State, Min_Land_Price, Max_Land_Price, Price);
      State.Land_Price := Price;
   end Prepare_Land_Price;

   procedure Buy_Land (State : in out Game_State; Amount : Long_Integer) is
      Price : constant Long_Integer := State.Land_Price;
   begin
      State.Land := State.Land + Amount;
      State.Grain := State.Grain - Amount * Price;
   end Buy_Land;

   procedure Sell_Land (State : in out Game_State; Amount : Long_Integer) is
      Price : constant Long_Integer := State.Land_Price;
   begin
      State.Land := State.Land - Amount;
      State.Grain := State.Grain + Amount * Price;
   end Sell_Land;

   procedure Feed_People (State : in out Game_State; Amount : Long_Integer) is
      Fed : constant Long_Integer := Amount / Food_Per_Person;
   begin
      State.Population_Ref := State.Population;
      State.Grain := State.Grain - Amount;
      if Fed >= State.Population then
         State.Starved := 0;
      else
         State.Starved := State.Population - Fed;
      end if;
   end Feed_People;

   procedure Plant_Seeds (State : in out Game_State; Amount : Long_Integer) is
      Needs    : constant Long_Integer := Amount / Seed_Divisor;
      Harvest  : Long_Integer := 0;
      Rat_Roll : Long_Integer := 0;
   begin
      State.Grain := State.Grain - Needs;
      Next_Random (State, Min_Yield, Max_Yield, Harvest);
      State.Yield := Harvest;
      State.Rats_Ate := 0;
      Next_Random (State, 1, 5, Rat_Roll);
      if Rat_Roll mod 2 = 0 then
         State.Rats_Ate := State.Grain / Rat_Roll;
      end if;
      State.Grain := State.Grain - State.Rats_Ate + Amount * State.Yield;
   end Plant_Seeds;

   procedure Process_Events (State : in out Game_State) is
      Roll         : Long_Integer := 0;
      Newcomers    : Long_Integer := 0;
      Survivors    : Long_Integer := 0;
      Year_Percent : Long_Integer := 0;
      Plague_Roll  : Long_Integer := 0;
   begin
      if State.Population_Ref > 0 then
         Year_Percent :=
           (100 * State.Starved) / State.Population_Ref;
      else
         Year_Percent := 0;
      end if;

      State.Plague_Deaths := 0;
      State.Plague_Struck := False;

      if 100 * State.Starved >
        Impeach_Percent * State.Population_Ref
      then
         State.Years_Played := State.Years_Played + 1;
         State.Total_Starved := State.Total_Starved + State.Starved;
         State.Starvation_Sum := State.Starvation_Sum + Year_Percent;
         if State.Starved >= State.Population_Ref then
            State.Population := 0;
         else
            State.Population := State.Population_Ref - State.Starved;
         end if;
         State.Immigrants := 0;
         State.Outcome := Impeached;
         return;
      end if;

      State.Years_Played := State.Years_Played + 1;
      State.Total_Starved := State.Total_Starved + State.Starved;
      State.Starvation_Sum := State.Starvation_Sum + Year_Percent;
      State.Population := State.Population_Ref - State.Starved;

      Next_Random (State, 1, 5, Roll);
      if State.Population_Ref = 0 then
         Newcomers := 0;
      else
         Newcomers :=
           (Roll * (20 * State.Land + State.Grain))
             / (100 * State.Population_Ref)
           + 1;
      end if;
      State.Immigrants := Newcomers;
      State.Population := State.Population + Newcomers;

      Next_Random (State, 1, 100, Plague_Roll);
      if Plague_Roll <= Plague_Percent then
         State.Plague_Struck := True;
         Survivors := State.Population / 2;
         State.Plague_Deaths := State.Population - Survivors;
         State.Population := Survivors;
      end if;

      if State.Year >= Term_Years then
         State.Outcome := Completed;
      else
         State.Year := State.Year + 1;
      end if;
   end Process_Events;

   function Average_Starvation (State : Game_State) return Long_Integer is
   begin
      if State.Years_Played > 0 then
         return State.Starvation_Sum / State.Years_Played;
      end if;
      return 0;
   end Average_Starvation;

   function Land_Per_Person (State : Game_State) return Long_Integer is
   begin
      if State.Population > 0 then
         return State.Land / State.Population;
      end if;
      return 0;
   end Land_Per_Person;

end Kingdom.Logic;

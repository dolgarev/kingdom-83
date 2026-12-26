package body Euforia.Logic with SPARK_Mode => On is
   function Clamp_Add
     (Value  : Long_Integer;
      Amount : Long_Integer) return Long_Integer
   is
   begin
      if Amount >= Max_Resource - Value then
         return Max_Resource;
      else
         return Value + Amount;
      end if;
   end Clamp_Add;

   procedure Initialize
     (State : out Game_State;
      Seed  : Long_Integer := RNG.Initial_Seed)
   is
   begin
      State :=
        (Year                  => 1,
         Years_Played          => 0,
         Money                 => Initial_Money,
         Gold                  => Initial_Gold,
         Land                  => Initial_Land,
         Grain                 => Initial_Grain,
         Peasants              => Initial_Peasants,
         Guards                => Initial_Guards,
         Married               => False,
         Temples_Built         => 0,
         Temple_Fund           => 0,
         Caravan_Counter       => 0,
         Caravan_Investment    => 0,
         Pending_Marriage_War  => False,
         Pending_Vizier_Theft  => False,
         Pending_Vizier_Total  => 0,
         Last_Year_Vizier_Theft => 0,
         Random                => (Seed => Seed),
         Ending                => In_Progress,
         Prices                => Base_Prices,
         Allocation_Stage      => Allocation_Idle,
         Food_Allocated        => 0,
         Seed_Allocated        => 0,
         Last_Salary           => 0,
         Last_Harvest_Category => 0,
         Last_Harvest_Yield    => 0,
         Last_Harvest_Amount   => 0,
         Last_Rats             => 0,
         Last_Births           => 0,
         Last_Flight           => 0,
         Last_Guard_Desertion  => False,
         Last_Deserted         => 0,
         Last_Gold_Theft       => 0);
   end Initialize;

   function Food_Requirement (State : Game_State) return Long_Integer is
   begin
      return Food_Per_Person * (State.Peasants + State.Guards);
   end Food_Requirement;

   function Seed_Requirement (State : Game_State) return Long_Integer is
   begin
      if State.Land < State.Peasants then
         return State.Land;
      else
         return State.Peasants;
      end if;
   end Seed_Requirement;

   procedure Generate_Prices (State : in out Game_State) is
      Roll : Long_Integer;
      Base : Long_Integer;
   begin
      for Good in Good_Kind loop
         RNG.Draw (State.Random, 50, Roll);
         Base := Base_Prices (Good);
         State.Prices (Good) :=
           (Base * 75) / 100 + (Roll * Base) / 100;
      end loop;
   end Generate_Prices;

   function Can_Buy
     (State    : Game_State;
      Good     : Good_Kind;
      Quantity : Long_Integer) return Boolean
   is
   begin
      return Quantity >= 0
        and then Quantity <= Max_Resource
        and then State.Prices (Good) > 0
        and then Quantity * State.Prices (Good) <= State.Money
        and then Get_Good (State, Good) + Quantity <= Max_Resource;
   end Can_Buy;

   function Can_Sell
     (State    : Game_State;
      Good     : Good_Kind;
      Quantity : Long_Integer) return Boolean
   is
   begin
      return Quantity >= 0
        and then Quantity <= Max_Resource
        and then Quantity <= Get_Good (State, Good);
   end Can_Sell;

   procedure Buy
     (State    : in out Game_State;
      Good     : Good_Kind;
      Quantity : Long_Integer)
   is
      Cost : constant Long_Integer := Quantity * State.Prices (Good);
   begin
      State.Money := State.Money - Cost;
      case Good is
         when Gold_Good =>
            State.Gold := State.Gold + Quantity;
         when Land_Good =>
            State.Land := State.Land + Quantity;
         when Grain_Good =>
            State.Grain := State.Grain + Quantity;
         when Peasants_Good =>
            State.Peasants := State.Peasants + Quantity;
         when Guards_Good =>
            State.Guards := State.Guards + Quantity;
      end case;
   end Buy;

   procedure Sell
     (State    : in out Game_State;
      Good     : Good_Kind;
      Quantity : Long_Integer)
   is
      Proceeds : constant Long_Integer := Quantity * State.Prices (Good);
   begin
      State.Money := Clamp_Add (State.Money, Proceeds);
      case Good is
         when Gold_Good =>
            State.Gold := State.Gold - Quantity;
         when Land_Good =>
            State.Land := State.Land - Quantity;
         when Grain_Good =>
            State.Grain := State.Grain - Quantity;
         when Peasants_Good =>
            State.Peasants := State.Peasants - Quantity;
         when Guards_Good =>
            State.Guards := State.Guards - Quantity;
      end case;
   end Sell;

   procedure Begin_Allocation (State : in out Game_State) is
   begin
      State.Allocation_Stage := Allocation_Choosing;
      State.Food_Allocated := 0;
      State.Seed_Allocated := 0;
   end Begin_Allocation;

   procedure Auto_Allocate_Grain
     (State   : in out Game_State;
      Success : out Boolean)
   is
      Need_Food : constant Long_Integer := Food_Requirement (State);
      Need_Seed : constant Long_Integer := Seed_Requirement (State);
   begin
      if Need_Food + Need_Seed <= State.Grain then
         State.Grain := State.Grain - Need_Food - Need_Seed;
         State.Food_Allocated := Need_Food;
         State.Seed_Allocated := Need_Seed;
         State.Allocation_Stage := Allocation_Ready;
         Success := True;
      else
         State.Allocation_Stage := Allocation_Food;
         Success := False;
      end if;
   end Auto_Allocate_Grain;

   procedure Choose_Manual_Allocation (State : in out Game_State) is
   begin
      State.Allocation_Stage := Allocation_Food;
      State.Food_Allocated := 0;
      State.Seed_Allocated := 0;
   end Choose_Manual_Allocation;

   procedure Allocate_Food
     (State  : in out Game_State;
      Amount : Long_Integer)
   is
   begin
      State.Grain := State.Grain - Amount;
      State.Food_Allocated := Amount;
      State.Allocation_Stage := Allocation_Seed;
   end Allocate_Food;

   procedure Allocate_Seed
     (State  : in out Game_State;
      Amount : Long_Integer)
   is
   begin
      State.Grain := State.Grain - Amount;
      State.Seed_Allocated := Amount;
      State.Allocation_Stage := Allocation_Ready;
   end Allocate_Seed;

   procedure Resolve_Feeding
     (State  : in out Game_State;
      Status : out Feeding_Status)
   is
      Need      : constant Long_Integer := Food_Requirement (State);
      Allocated : constant Long_Integer := State.Food_Allocated;
      Roll      : Long_Integer;
   begin
      if Need = 0 then
         Status := Feeding_Satisfied;
      elsif Allocated >= Need then
         Status := Feeding_Satisfied;
      elsif 10 * Allocated >= 7 * Need then
         Status := Feeding_Warning;
      elsif 10 * Allocated >= 4 * Need then
         RNG.Draw (State.Random, 100, Roll);
         if Roll * Need < 100 * (Need - Allocated) then
            State.Ending := Revolution;
            State.Years_Played := State.Year;
            Status := Feeding_Revolution;
         else
            Status := Feeding_Unrest_Survived;
         end if;
      else
         State.Ending := Revolution;
         State.Years_Played := State.Year;
         Status := Feeding_Revolution;
      end if;
   end Resolve_Feeding;

   procedure Resolve_Vizier_Recovery
     (State     : in out Game_State;
      Caught    : out Boolean;
      Recovered : out Long_Integer)
   is
      Percentage : Long_Integer;
   begin
      Caught := False;
      Recovered := 0;
      if State.Pending_Vizier_Theft then
         RNG.Chance (State.Random, 15, Caught);
         if Caught then
            RNG.Draw_Range (State.Random, 50, 99, Percentage);
            Recovered :=
              (State.Pending_Vizier_Total * Percentage) / 100;
            State.Money := Clamp_Add (State.Money, Recovered);
            State.Pending_Vizier_Theft := False;
            State.Pending_Vizier_Total := 0;
         end if;
      end if;
   end Resolve_Vizier_Recovery;

   procedure Run_Economy
     (State  : in out Game_State;
      Result : out Economy_Result)
   is
      Feed_Status : Feeding_Status;
      Category    : Long_Integer;
      Yield       : Long_Integer;
      Area        : Long_Integer;
      Harvest     : Long_Integer;
      Percentage  : Long_Integer;
      Roll        : Long_Integer;
      Stolen      : Long_Integer;
      Excess      : Long_Integer;
      Flee        : Long_Integer;
      Born        : Long_Integer;
      Salary      : Long_Integer;
      Deserted    : Long_Integer;
   begin
      Resolve_Feeding (State, Feed_Status);
      if Feed_Status = Feeding_Revolution then
         State.Allocation_Stage := Allocation_Idle;
         Result := Revolution_Occurred;
         return;
      end if;

      State.Last_Salary := 0;
      State.Last_Harvest_Category := 0;
      State.Last_Harvest_Yield := 0;
      State.Last_Harvest_Amount := 0;
      State.Last_Rats := 0;
      State.Last_Births := 0;
      State.Last_Flight := 0;
      State.Last_Guard_Desertion := False;
      State.Last_Deserted := 0;
      State.Last_Gold_Theft := 0;
      State.Last_Year_Vizier_Theft := 0;

      --  Harvest.
      RNG.Draw (State.Random, 5, Category);
      Yield := Category * 2 + 3;
      if State.Land < State.Peasants then
         Area := State.Land;
      else
         Area := State.Peasants;
      end if;
      if State.Seed_Allocated < Area then
         Area := State.Seed_Allocated;
      end if;
      Harvest := Yield * Area;
      State.Last_Harvest_Category := Category;
      State.Last_Harvest_Yield := Yield;
      State.Last_Harvest_Amount := Harvest;
      State.Grain := Clamp_Add (State.Grain, Harvest);

      --  Rats.
      RNG.Draw (State.Random, 100, Roll);
      if Roll < 20 then
         RNG.Draw (State.Random, 20, Percentage);
         Stolen := (State.Grain * Percentage) / 100;
         State.Grain := State.Grain - Stolen;
         State.Last_Rats := Stolen;
      end if;

      --  Peasant flight.
      if State.Peasants > State.Land then
         Excess := State.Peasants - State.Land;
         RNG.Draw (State.Random, Excess, Flee);
         State.Peasants := State.Peasants - Flee;
         State.Last_Flight := Flee;
      end if;

      --  Births.
      RNG.Draw_Range (State.Random, 6, 15, Percentage);
      Born := (State.Peasants * Percentage) / 100;
      State.Peasants := Clamp_Add (State.Peasants, Born);
      State.Last_Births := Born;

      --  Guard salary and possible desertion.
      Salary :=
        State.Guards * Guard_Salary_Per_Person + Guard_Chief_Salary;
      if Salary > State.Money then
         State.Last_Guard_Desertion := True;
         RNG.Draw_Range (State.Random, 6, 15, Percentage);
         Deserted := (State.Guards * Percentage) / 100;
         State.Guards := State.Guards - Deserted;
         State.Last_Deserted := Deserted;
         Salary :=
           State.Guards * Guard_Salary_Per_Person + Guard_Chief_Salary;
         if Salary > State.Money then
            Salary := State.Money;
         end if;
      end if;
      State.Money := State.Money - Salary;
      State.Last_Salary := Salary;

      --  Gold theft.
      if State.Gold > 0 then
         RNG.Draw (State.Random, 100, Roll);
         if Roll < 20 then
            RNG.Draw (State.Random, 25, Percentage);
            Stolen := (State.Gold * Percentage) / 100;
            State.Gold := State.Gold - Stolen;
            State.Last_Gold_Theft := Stolen;
         end if;
      end if;

      --  Vizier theft.
      if State.Money > 0 then
         RNG.Draw (State.Random, 100, Roll);
         if Roll < 10 then
            RNG.Draw (State.Random, 25, Percentage);
            Stolen := (State.Money * Percentage) / 100;
            State.Money := State.Money - Stolen;
            if Stolen > 0 then
               State.Pending_Vizier_Theft := True;
               State.Pending_Vizier_Total :=
                 State.Pending_Vizier_Total + Stolen;
               State.Last_Year_Vizier_Theft := Stolen;
            end if;
         end if;
      end if;

      State.Allocation_Stage := Allocation_Idle;
      Result := Year_Finished;
   end Run_Economy;

   procedure End_Game
     (State  : in out Game_State;
      Reason : Ending_Kind)
   is
   begin
      State.Ending := Reason;
      State.Years_Played := State.Year;
   end End_Game;

   procedure End_Year
     (State            : in out Game_State;
      Continue_Playing : Boolean)
   is
   begin
      if State.Year >= Term_Years then
         State.Ending := Term_Completed;
         State.Years_Played := Term_Years;
      elsif not Continue_Playing then
         State.Ending := Retired;
         State.Years_Played := State.Year;
      else
         State.Years_Played := State.Year;
         State.Year := State.Year + 1;
      end if;
   end End_Year;

   function Build_Final_Result (State : Game_State) return Final_Result is
   begin
      return
        (Ending       => State.Ending,
         Years_Played => State.Years_Played,
         Breakdown    => Score_Breakdown (State),
         Total        => Total_Score (State),
         Band         => Rating_For_State (State));
   end Build_Final_Result;

   function Score_Breakdown (State : Game_State) return Score_Array is
   begin
      return
        [Money_Score    => State.Money / 1_000,
         Gold_Score     => State.Gold * 2,
         Land_Score     => State.Land / 5,
         Grain_Score    => State.Grain / 100,
         Peasants_Score => State.Peasants / 20,
         Guards_Score   => State.Guards / 10,
         Temples_Score  => State.Temples_Built * Temple_Score,
         Years_Score    => State.Years_Played * 10];
   end Score_Breakdown;

   function Total_Score (State : Game_State) return Long_Integer is
      Parts : constant Score_Array := Score_Breakdown (State);
      Total : Long_Integer := 0;
   begin
      for Part in Score_Component_Kind loop
         Total := Total + Parts (Part);
      end loop;
      return Total;
   end Total_Score;

   function Rating_For_Score (Score : Long_Integer) return Rating_Band is
   begin
      if Score <= 100 then
         return 1;
      elsif Score <= 300 then
         return 2;
      elsif Score <= 500 then
         return 3;
      elsif Score <= 1_000 then
         return 4;
      elsif Score <= 3_000 then
         return 5;
      elsif Score <= 5_000 then
         return 6;
      elsif Score <= 10_000 then
         return 7;
      elsif Score <= 100_000 then
         return 8;
      else
         return 9;
      end if;
   end Rating_For_Score;

   function Rating_For_State (State : Game_State) return Rating_Band is
   begin
      return Rating_For_Score (Total_Score (State));
   end Rating_For_State;

   function Rating_Message (Band : Rating_Band) return String is
   begin
      case Band is
         when 1 =>
            return "Better suited to herding geese than ruling peasants.";
         when 2 =>
            return "A beginner's result; at least you survived.";
         when 3 =>
            return "Something, but not much.";
         when 4 =>
            return "Now something is working.";
         when 5 =>
            return "Not bad, quite good.";
         when 6 =>
            return "You seem to know how to play.";
         when 7 =>
            return "Impressive; a professional performance.";
         when 8 =>
            return "Forgive them, Lord; you certainly delivered.";
         when 9 =>
            return "No pity, no mercy, no regret!";
      end case;
   end Rating_Message;
end Euforia.Logic;

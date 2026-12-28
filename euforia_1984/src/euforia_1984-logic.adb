package body Euforia_1984.Logic with SPARK_Mode => On is
   package RNG renames Euforia_1984.RNG;

   procedure Initialize (State : out Game_State; Seed : Long_Integer) is
      Roll : Long_Integer;
      Generated : Game_State :=
        (Year => Initial_Year,
         Population => Initial_Population,
         Land => Initial_Land,
         Grain => Initial_Grain,
         Unrest => Initial_Unrest,
         Unrest_Delta => 0,
         Rating => Deposition_Threshold,
         Land_Price => Min_Land_Price,
         Locust_Timer => 0,
         Seeded_Acres => 0,
         Labor_Base => 0,
         Food_Allocated => 0,
         Mercenaries_Hired => 0,
         War_Phase => War_Not_Ready,
         War_Result => War_None,
         War_Eligible => False,
         War_W1 => 0,
         War_Weight => 0,
         War_Wage => 0,
         War_N1 => 0,
         Mercenary_Robbery => False,
         Births => 0,
         Old_Age_Deaths => 0,
         Famine_Deaths => 0,
         Disease_Deaths => 0,
         War_Deaths => 0,
         Robbery_Deaths => 0,
         Land_Bought => 0,
         Land_Sold => 0,
         Land_War_Change => 0,
         Grain_Land_Paid => 0,
         Grain_Land_Received => 0,
         Harvest_Yield => 0,
         Harvest_Amount => 0,
         Locust_Occurred => False,
         Food_Used => 0,
         Seed_Used => 0,
         Rats_Loss => 0,
         Mercenary_Payment => 0,
         Grain_War_Change => 0,
         Grain_Robbery_Loss => 0,
         Ending => In_Progress,
         Random => (Seed => Seed));
   begin
      RNG.Unit_Roll (Generated.Random, Roll);
      Generated.Locust_Timer := (9_000 * Roll) / Quantity_Base;
      State := Generated;
   end Initialize;

   procedure Generate_Land_Price (State : in out Game_State) is
      Roll : Long_Integer;
   begin
      RNG.Unit_Roll (State.Random, Roll);
      State.Land_Price := Min_Land_Price + (8 * Roll) / Quantity_Base;
   end Generate_Land_Price;

   function Max_Buy_Land
     (State : Game_State;
      Price : Long_Integer) return Long_Integer
   is
      Affordable : constant Long_Integer := State.Grain / Price;
      Land_Room : constant Long_Integer := Max_Resource - State.Land;
   begin
      if Affordable < Land_Room then
         return Affordable;
      else
         return Land_Room;
      end if;
   end Max_Buy_Land;

   function Can_Buy_Land
     (State    : Game_State;
      Price    : Long_Integer;
      Quantity : Long_Integer) return Boolean
   is
   begin
      return Quantity >= 0
        and then Quantity <= Max_Resource - State.Land
        and then Quantity <= State.Grain / Price;
   end Can_Buy_Land;

   procedure Buy_Land
     (State    : in out Game_State;
      Price    : Long_Integer;
      Quantity : Long_Integer)
   is
      Cost : constant Long_Integer := Quantity * Price;
   begin
      if Quantity = 0 then
         return;
      end if;
      State.Grain := State.Grain - Cost;
      State.Land := State.Land + Quantity;
      State.Land_Bought := State.Land_Bought + Quantity;
      State.Grain_Land_Paid := State.Grain_Land_Paid + Cost;
   end Buy_Land;

   function Adjusted_Sell_Price
     (State       : Game_State;
      Price       : Long_Integer;
      Quantity    : Long_Integer) return Long_Integer
   is
      Adjusted : Long_Integer := Price;
   begin
      if Quantity = 0 or else Quantity >= State.Land then
         return Price;
      end if;
      if 10 * Quantity > State.Land then
         Adjusted := Adjusted - 1;
         if 5 * Quantity >= State.Land then
            Adjusted := Adjusted - 1;
         end if;
      end if;
      if Adjusted < Min_Adjusted_Land_Price then
         Adjusted := Min_Adjusted_Land_Price;
      end if;
      return Adjusted;
   end Adjusted_Sell_Price;

   function Can_Sell_Land
     (State    : Game_State;
      Quantity : Long_Integer) return Boolean
   is
   begin
      return Quantity >= 0
        and then Quantity < State.Land
        and then Quantity <= Max_Resource;
   end Can_Sell_Land;

   procedure Sell_Land
     (State          : in out Game_State;
      Price          : Long_Integer;
      Quantity       : Long_Integer;
      Adjusted_Price : out Long_Integer)
   is
      Proceeds : Long_Integer;
   begin
      Adjusted_Price := Adjusted_Sell_Price (State, Price, Quantity);
      Proceeds := Quantity * Adjusted_Price;
      if Proceeds > Max_Resource - State.Grain then
         Proceeds := Max_Resource - State.Grain;
      end if;
      State.Grain := State.Grain + Proceeds;
      State.Land := State.Land - Quantity;
      State.Land_Sold := State.Land_Sold + Quantity;
      State.Grain_Land_Received := State.Grain_Land_Received + Proceeds;
   end Sell_Land;

   function Max_Seeded_Acres (State : Game_State) return Long_Integer is
      Capacity : Long_Integer;
      Result   : Long_Integer;
   begin
      if State.Population >= Max_Resource / Max_Acres_Per_Person then
         Capacity := Max_Resource;
      else
         Capacity := State.Population * Max_Acres_Per_Person;
      end if;
      Result := State.Grain;
      if State.Land < Result then
         Result := State.Land;
      end if;
      if Capacity < Result then
         Result := Capacity;
      end if;
      if Result > Max_Resource then
         Result := Max_Resource;
      end if;
      return Result;
   end Max_Seeded_Acres;

   function Can_Seed
     (State  : Game_State;
      Amount : Long_Integer) return Boolean
   is
   begin
      return Amount >= 0 and then Amount <= Max_Seeded_Acres (State);
   end Can_Seed;

   procedure Allocate_Seed
     (State      : in out Game_State;
      Amount     : Long_Integer;
      Labor_Base : out Long_Integer)
   is
      Ten_Pop : Long_Integer;
   begin
      State.Grain := State.Grain - Amount * Seeding_Per_Acre;
      State.Seeded_Acres := Amount;
      State.Seed_Used := Amount * Seeding_Per_Acre;
      Ten_Pop := State.Population * 10;
      if Ten_Pop >= Amount then
         Labor_Base := (Ten_Pop - Amount) / 20;
      else
         Labor_Base := 0;
      end if;
      State.Labor_Base := Labor_Base;
   end Allocate_Seed;

   procedure Allocate_Food
     (State  : in out Game_State;
      Amount : Long_Integer)
   is
   begin
      State.Grain := State.Grain - Amount;
      State.Food_Allocated := Amount;
      State.Food_Used := Amount;
   end Allocate_Food;

   procedure Resolve_Feeding (State : in out Game_State) is
      Population_Before : constant Long_Integer := State.Population;
      Fed_People : constant Long_Integer :=
        State.Food_Allocated / Food_Per_Person;
      Raw_Delta : constant Long_Integer := Population_Before - Fed_People;
      Ten_Pop : Long_Integer;
   begin
      if Fed_People >= Population_Before then
         State.Famine_Deaths := 0;
      else
         State.Famine_Deaths := Population_Before - Fed_People;
         State.Population := Fed_People;
      end if;

      if Raw_Delta < -5 then
         State.Unrest_Delta := -5;
      elsif Raw_Delta <= 0 then
         State.Unrest_Delta := Raw_Delta;
      elsif Raw_Delta < 5 then
         State.Unrest_Delta := 5;
      else
         State.Unrest_Delta := Raw_Delta;
      end if;

      if State.Population >= Max_Resource / Max_Acres_Per_Person then
         Ten_Pop := Max_Resource * 10;
      else
         Ten_Pop := State.Population * 10;
      end if;
      if Ten_Pop >= State.Seeded_Acres then
         State.Labor_Base := (Ten_Pop - State.Seeded_Acres) / 20;
      else
         State.Labor_Base := 0;
      end if;
   end Resolve_Feeding;

   procedure Process_Harvest_And_Rats (State : in out Game_State) is
      Roll : Long_Integer;
      Yield : Long_Integer;
      Labor_Cap : Long_Integer;
      Harvested_Area : Long_Integer;
      Harvest : Long_Integer;
      Divisor_Scaled : Long_Integer;
      Loss : Long_Integer;
   begin
      RNG.Unit_Roll (State.Random, Roll);
      Yield := 5 + (4 * Roll) / Quantity_Base;

      RNG.Unit_Roll (State.Random, Roll);
      State.Locust_Timer :=
        State.Locust_Timer + 1_000 + (1_000 * Roll) / Quantity_Base;
      if State.Locust_Timer >= 10_500 then
         State.Locust_Occurred := True;
         Yield := (Yield / 2) - 1;
         State.Locust_Timer := 0;
      else
         State.Locust_Occurred := False;
      end if;

      Labor_Cap := 10 * (State.Population - 2 * State.Labor_Base);
      if Labor_Cap < 0 then
         Labor_Cap := 0;
      end if;
      if State.Seeded_Acres < Labor_Cap then
         Harvested_Area := State.Seeded_Acres;
      else
         Harvested_Area := Labor_Cap;
      end if;
      Harvest := Yield * Harvested_Area;
      State.Harvest_Yield := Yield;
      State.Harvest_Amount := Harvest;
      if Harvest > Max_Resource - State.Grain then
         State.Grain := Max_Resource;
      else
         State.Grain := State.Grain + Harvest;
      end if;

      RNG.Unit_Roll (State.Random, Roll);
      if Roll < 250_000 then
         RNG.Unit_Roll (State.Random, Roll);
         Divisor_Scaled := 7_000_000 + 6 * Roll;
         Loss := (State.Grain * Quantity_Base) / Divisor_Scaled;
         State.Grain := State.Grain - Loss;
         State.Rats_Loss := Loss;
      else
         State.Rats_Loss := 0;
      end if;
   end Process_Harvest_And_Rats;

   procedure Process_Epidemics_And_Population
     (State    : in out Game_State;
      Eligible : Boolean)
   is
      Roll : Long_Integer;
      Deaths : Long_Integer;
      Births : Long_Integer;
      Old_Age : Long_Integer;
      New_Population : Long_Integer;
   begin
      State.Disease_Deaths := 0;
      State.Births := 0;

      if Eligible then
         RNG.Unit_Roll (State.Random, Roll);
         if Roll < 40_000 then
            Deaths := State.Population / 2;
            State.Population := State.Population - Deaths;
            State.Disease_Deaths := Deaths;
            State.Unrest_Delta := State.Unrest_Delta + Deaths / 3;
         else
            RNG.Unit_Roll (State.Random, Roll);
            if Roll < 200_000 then
               Deaths := State.Population / 10;
               State.Population := State.Population - Deaths;
               State.Disease_Deaths := Deaths;
               State.Unrest_Delta := State.Unrest_Delta + Deaths / 3;
            end if;
         end if;

         RNG.Unit_Roll (State.Random, Roll);
         Births :=
           (State.Population * (1_800_000 + Roll)) / 20_000_000 + 1;
         State.Births := Births;
      end if;

      RNG.Unit_Roll (State.Random, Roll);
      Old_Age :=
        (State.Population * (4_000_000 + 3 * Roll)) / 100_000_000;
      State.Old_Age_Deaths := Old_Age;

      New_Population := State.Population + State.Births;
      if Old_Age >= New_Population then
         New_Population := 0;
      else
         New_Population := New_Population - Old_Age;
      end if;
      if New_Population > Max_Resource then
         New_Population := Max_Resource;
      end if;
      State.Population := New_Population;
   end Process_Epidemics_And_Population;

   function Scale_Multiply
     (A       : Long_Integer;
      B       : Long_Integer;
      Div     : Long_Integer;
      Cap     : Long_Integer) return Long_Integer
   is
      Threshold : Long_Integer;
   begin
      if A = 0 or else B = 0 then
         return 0;
      end if;
      Threshold := (Cap * Div) / A;
      if B > Threshold then
         return Cap;
      end if;
      return (A * B) / Div;
   end Scale_Multiply;

   procedure Begin_War_Phase (State : in out Game_State) is
      W1 : Long_Integer;
      W2 : Long_Integer;
      W3 : Long_Integer;
      Roll : Long_Integer;
      Wage : Long_Integer;
   begin
      State.Mercenaries_Hired := 0;
      State.War_Result := War_None;
      State.Mercenary_Robbery := False;
      State.War_W1 := 0;
      State.War_Weight := 0;
      State.War_Wage := 0;
      State.War_N1 := 0;

      if State.Population < War_Min_Population then
         State.War_Eligible := False;
         State.War_Phase := War_Skipped;
         return;
      end if;

      State.War_Eligible := True;

      W2 := (State.Land * Quantity_Base) / (State.Population * 15);
      if W2 > Quantity_Base then
         W2 := W2 - Quantity_Base;
      else
         W2 := 0;
      end if;

      W1 := (State.Grain * Quantity_Base) / (State.Population * 50);
      if W1 > Quantity_Base then
         W1 := W1 - Quantity_Base;
      else
         W1 := 0;
      end if;

      W3 := 150_000 + (15 * (Quantity_Base + W1 + W2)) / 100;
      if W3 > 600_000 then
         W3 := 600_000;
      end if;

      RNG.Unit_Roll (State.Random, Roll);
      if Roll >= W3 then
         State.War_Phase := War_No_Threat;
         return;
      end if;

      State.War_Phase := War_Threat;
      State.War_W1 := W1;
      RNG.Unit_Roll (State.Random, Roll);
      Wage := 70 + (30 * Roll + 15 * W1) / Quantity_Base;
      if Wage > Max_Resource then
         Wage := Max_Resource;
      end if;
      State.War_Wage := Wage;
   end Begin_War_Phase;

   function Mobilization_Available (State : Game_State) return Boolean is
     (State.Population - State.Labor_Base >= 1);

   procedure Resolve_War_Phase
     (State       : in out Game_State;
      Mobilize    : Boolean;
      Mercenaries : Long_Integer)
   is
      Pop_Before   : constant Long_Integer := State.Population;
      Land_Before  : constant Long_Integer := State.Land;
      Grain_Before : constant Long_Integer := State.Grain;
      W            : Long_Integer := 250_000;
      Boost        : Long_Integer;
      Diff         : Long_Integer;
      N1           : Long_Integer;
      Roll         : Long_Integer;
      R            : Long_Integer;
      Sq_Term      : Long_Integer;
      Deaths       : Long_Integer;
      Land_Gain    : Long_Integer;
      Grain_Gain   : Long_Integer;
      Land_Loss    : Long_Integer;
      Grain_Loss   : Long_Integer;
      Cost         : Long_Integer;
      Rob_Deaths   : Long_Integer;
      Rob_Grain    : Long_Integer;
   begin
      if Mobilize and then Mobilization_Available (State) then
         State.Unrest_Delta := State.Unrest_Delta + 5;
         Diff := State.Population - State.Labor_Base;
         Boost := (825 * Diff * Quantity_Base) / (100 * State.Land);
         if Boost >= Max_Weight_Scaled - W then
            W := Max_Weight_Scaled;
         else
            W := W + Boost;
         end if;
      end if;

      State.Mercenaries_Hired := Mercenaries;
      N1 := (75 * (Mercenaries + State.Labor_Base) * Quantity_Base)
        / State.Land;
      State.War_N1 := N1;
      W := Scale_Multiply
        (W, N1 + 100_000, Quantity_Base, Max_Weight_Scaled);
      State.War_Weight := W;

      RNG.Unit_Roll (State.Random, Roll);
      if Roll > W then
         State.War_Result := War_Peace;
      else
         if N1 >= Quantity_Base / 2 then
            R := Scale_Multiply
              (W, 100_000 + N1, Quantity_Base, Quantity_Base);
         else
            Sq_Term := (2 * N1 * N1) / Quantity_Base;
            R := Scale_Multiply
              (W, 100_000 + Sq_Term, Quantity_Base, Quantity_Base);
         end if;
         RNG.Unit_Roll (State.Random, Roll);
         if Roll < R then
            State.War_Result := War_Victory;
            Deaths := Pop_Before / 4;
            State.Population := Pop_Before - Deaths;
            State.War_Deaths := Deaths;
            Land_Gain := Land_Before / 2;
            if Land_Gain > Max_Resource - Land_Before then
               State.Land := Max_Resource;
            else
               State.Land := Land_Before + Land_Gain;
            end if;
            State.Land_War_Change := State.Land_War_Change + Land_Gain;
            Grain_Gain := Grain_Before / 4;
            if Grain_Gain > Max_Resource - Grain_Before then
               State.Grain := Max_Resource;
            else
               State.Grain := Grain_Before + Grain_Gain;
            end if;
            State.Grain_War_Change :=
              State.Grain_War_Change + Grain_Gain;
            State.Unrest_Delta := State.Unrest_Delta
              + (10 * Quantity_Base) / W;
         else
            State.War_Result := War_Defeat;
            Deaths := Pop_Before / 2;
            State.Population := Pop_Before - Deaths;
            State.War_Deaths := Deaths;
            Land_Loss := Land_Before / 2;
            State.Land := Land_Before - Land_Loss;
            State.Land_War_Change := State.Land_War_Change - Land_Loss;
            Grain_Loss := Grain_Before / 2;
            State.Grain := Grain_Before - Grain_Loss;
            State.Grain_War_Change :=
              State.Grain_War_Change - Grain_Loss;
            State.Unrest_Delta := State.Unrest_Delta
              + (50 * Quantity_Base) / W;
         end if;
      end if;

      Cost := State.Mercenaries_Hired * State.War_Wage;
      if Cost <= State.Grain then
         State.Grain := State.Grain - Cost;
         State.Mercenary_Payment := Cost;
         State.Mercenary_Robbery := False;
      else
         Rob_Deaths := (3 * State.Population) / 4;
         Rob_Grain := (3 * State.Grain) / 4;
         State.Population := State.Population - Rob_Deaths;
         State.Grain := State.Grain - Rob_Grain;
         State.Robbery_Deaths := Rob_Deaths;
         State.Grain_Robbery_Loss := Rob_Grain;
         State.Mercenary_Payment := 0;
         State.Mercenary_Robbery := True;
      end if;

      State.War_Phase := War_Not_Ready;
   end Resolve_War_Phase;

   function Evaluate_Ending (State : Game_State) return Ending_Kind is
   begin
      if State.Population <= Emigration_Threshold then
         return Emigrated;
      elsif State.Unrest >= Execution_Threshold then
         return Executed;
      elsif State.Unrest >= Deposition_Threshold then
         return Deposed;
      elsif State.Mercenaries_Hired > 0
        and then State.Mercenaries_Hired * State.Grain
          >= 100 * State.Population * State.Population
      then
         return Mercenaries_Seized_Power;
      else
         return In_Progress;
      end if;
   end Evaluate_Ending;

   procedure Finish_Year (State : in out Game_State) is
      New_Unrest : Long_Integer := State.Unrest + State.Unrest_Delta;
   begin
      if New_Unrest < 0 then
         New_Unrest := 0;
      end if;
      State.Unrest := New_Unrest;
      State.Rating := Deposition_Threshold - New_Unrest;
      State.Ending := Evaluate_Ending (State);
   end Finish_Year;

   procedure Advance_Year (State : in out Game_State) is
   begin
      State.Year := State.Year + 1;
      State.Unrest_Delta := 0;
      State.Seeded_Acres := 0;
      State.Labor_Base := 0;
      State.Food_Allocated := 0;
      State.Mercenaries_Hired := 0;
      State.War_Phase := War_Not_Ready;
      State.War_Result := War_None;
      State.War_Eligible := False;
      State.War_W1 := 0;
      State.War_Weight := 0;
      State.War_Wage := 0;
      State.War_N1 := 0;
      State.Mercenary_Robbery := False;
      State.Births := 0;
      State.Old_Age_Deaths := 0;
      State.Famine_Deaths := 0;
      State.Disease_Deaths := 0;
      State.War_Deaths := 0;
      State.Robbery_Deaths := 0;
      State.Land_Bought := 0;
      State.Land_Sold := 0;
      State.Land_War_Change := 0;
      State.Grain_Land_Paid := 0;
      State.Grain_Land_Received := 0;
      State.Harvest_Yield := 0;
      State.Harvest_Amount := 0;
      State.Locust_Occurred := False;
      State.Food_Used := 0;
      State.Seed_Used := 0;
      State.Rats_Loss := 0;
      State.Mercenary_Payment := 0;
      State.Grain_War_Change := 0;
      State.Grain_Robbery_Loss := 0;
      State.Ending := In_Progress;
   end Advance_Year;
end Euforia_1984.Logic;

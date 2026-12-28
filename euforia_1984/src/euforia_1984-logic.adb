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
end Euforia_1984.Logic;

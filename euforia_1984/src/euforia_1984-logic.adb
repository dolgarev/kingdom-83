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
         Random => (RNG.Generator with Seed => Seed));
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
end Euforia_1984.Logic;

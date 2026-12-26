with Euforia.RNG;

package Euforia.Logic with SPARK_Mode => On is
   Max_Resource : constant Long_Integer := 100_000_000;
   Term_Years : constant Long_Integer := 50;

   Initial_Money : constant Long_Integer := 10_000;
   Initial_Gold : constant Long_Integer := 0;
   Initial_Land : constant Long_Integer := 100;
   Initial_Grain : constant Long_Integer := 1_000;
   Initial_Peasants : constant Long_Integer := 100;
   Initial_Guards : constant Long_Integer := 100;

   Food_Per_Person : constant Long_Integer := 3;
   Seed_Per_Hectare : constant Long_Integer := 1;
   Guard_Salary_Per_Person : constant Long_Integer := 10;
   Guard_Chief_Salary : constant Long_Integer := 10;
   Temple_Threshold : constant Long_Integer := 100_000;
   Temple_Score : constant Long_Integer := 200;

   type Resource_Kind is
     (Money_Item,
      Gold_Item,
      Land_Item,
      Grain_Item,
      Peasants_Item,
      Guards_Item);

   type Good_Kind is
     (Gold_Good,
      Land_Good,
      Grain_Good,
      Peasants_Good,
      Guards_Good);

   type Price_Array is array (Good_Kind) of Long_Integer;
   type Resource_Array is array (Resource_Kind) of Long_Integer;

   Base_Prices : constant Price_Array :=
     [Gold_Good     => 1_000,
      Land_Good     => 200,
      Grain_Good    => 10,
      Peasants_Good => 50,
      Guards_Good   => 100];

   Minimum_Prices : constant Price_Array :=
     [Gold_Good     => 750,
      Land_Good     => 150,
      Grain_Good    => 7,
      Peasants_Good => 37,
      Guards_Good   => 75];

   Maximum_Prices : constant Price_Array :=
     [Gold_Good     => 1_240,
      Land_Good     => 248,
      Grain_Good    => 11,
      Peasants_Good => 61,
      Guards_Good   => 124];

   type Score_Component_Kind is
     (Money_Score,
      Gold_Score,
      Land_Score,
      Grain_Score,
      Peasants_Score,
      Guards_Score,
      Temples_Score,
      Years_Score);

   type Score_Array is array (Score_Component_Kind) of Long_Integer;
   type Rating_Band is range 1 .. 9;

   type Ending_Kind is
     (In_Progress,
      Revolution,
      King_Died,
      Retired,
      Term_Completed);

   type Game_State is record
      Year : Long_Integer := 1;
      Years_Played : Long_Integer := 0;
      Money : Long_Integer := Initial_Money;
      Gold : Long_Integer := Initial_Gold;
      Land : Long_Integer := Initial_Land;
      Grain : Long_Integer := Initial_Grain;
      Peasants : Long_Integer := Initial_Peasants;
      Guards : Long_Integer := Initial_Guards;
      Married : Boolean := False;
      Temples_Built : Long_Integer := 0;
      Temple_Fund : Long_Integer := 0;
      Caravan_Counter : Long_Integer := 0;
      Caravan_Investment : Long_Integer := 0;
      Pending_Marriage_War : Boolean := False;
      Pending_Vizier_Theft : Boolean := False;
      Pending_Vizier_Total : Long_Integer := 0;
      Last_Year_Vizier_Theft : Long_Integer := 0;
      Random : RNG.Generator;
      Ending : Ending_Kind := In_Progress;
      Prices : Price_Array := Base_Prices;
   end record;

   function Invariant (State : Game_State) return Boolean is
     (State.Year >= 1
      and then State.Year <= Term_Years
      and then State.Years_Played >= 0
      and then State.Years_Played <= Term_Years
      and then State.Money >= 0
      and then State.Money <= Max_Resource
      and then State.Gold >= 0
      and then State.Gold <= Max_Resource
      and then State.Land >= 0
      and then State.Land <= Max_Resource
      and then State.Grain >= 0
      and then State.Grain <= Max_Resource
      and then State.Peasants >= 0
      and then State.Peasants <= Max_Resource
      and then State.Guards >= 0
      and then State.Guards <= Max_Resource
      and then State.Temples_Built >= 0
      and then State.Temples_Built <= Max_Resource
      and then State.Temple_Fund >= 0
      and then State.Temple_Fund <= Max_Resource
      and then State.Caravan_Counter >= 0
      and then State.Caravan_Counter <= 5
      and then State.Caravan_Investment >= 0
      and then State.Caravan_Investment <= Max_Resource
      and then State.Pending_Vizier_Total >= 0
      and then State.Pending_Vizier_Total <= Max_Resource
      and then State.Last_Year_Vizier_Theft >= 0
      and then State.Last_Year_Vizier_Theft <= Max_Resource
      and then RNG.Invariant (State.Random)
      and then (for all G in Good_Kind =>
                  State.Prices (G) >= 1 and then State.Prices (G) <= 1_240));

   function To_Resource (Good : Good_Kind) return Resource_Kind is
     (case Good is
         when Gold_Good     => Gold_Item,
         when Land_Good     => Land_Item,
         when Grain_Good    => Grain_Item,
         when Peasants_Good => Peasants_Item,
         when Guards_Good   => Guards_Item);

   function Get_Resource
     (State : Game_State;
      Kind  : Resource_Kind) return Long_Integer is
     (case Kind is
         when Money_Item    => State.Money,
         when Gold_Item     => State.Gold,
         when Land_Item     => State.Land,
         when Grain_Item    => State.Grain,
         when Peasants_Item => State.Peasants,
         when Guards_Item   => State.Guards);

   function Get_Good
     (State : Game_State;
      Good  : Good_Kind) return Long_Integer is
     (Get_Resource (State, To_Resource (Good)));

   function Clamp_Add
     (Value  : Long_Integer;
      Amount : Long_Integer) return Long_Integer
     with Pre  => Value >= 0
                  and then Value <= Max_Resource
                  and then Amount >= 0,
          Post => Clamp_Add'Result >= Value
                  and then Clamp_Add'Result <= Max_Resource
                  and then (if Clamp_Add'Result < Max_Resource then
                               Clamp_Add'Result = Value + Amount);

   procedure Initialize
     (State : out Game_State;
      Seed  : Long_Integer := RNG.Initial_Seed)
     with Pre  => RNG.Is_Valid_Seed (Seed),
          Post => Invariant (State)
                  and then State.Year = 1
                  and then State.Years_Played = 0
                  and then State.Money = Initial_Money
                  and then State.Gold = Initial_Gold
                  and then State.Land = Initial_Land
                  and then State.Grain = Initial_Grain
                  and then State.Peasants = Initial_Peasants
                  and then State.Guards = Initial_Guards
                  and then not State.Married
                  and then State.Temples_Built = 0
                  and then State.Temple_Fund = 0
                  and then State.Caravan_Counter = 0
                  and then State.Caravan_Investment = 0
                  and then not State.Pending_Marriage_War
                  and then not State.Pending_Vizier_Theft
                  and then State.Pending_Vizier_Total = 0
                  and then State.Last_Year_Vizier_Theft = 0
                  and then State.Random.Seed = Seed
                  and then State.Ending = In_Progress
                  and then State.Prices = Base_Prices;

   procedure Generate_Prices (State : in out Game_State)
     with Pre  => Invariant (State),
          Post => Invariant (State)
                  and then (for all G in Good_Kind =>
                              State.Prices (G) >= Minimum_Prices (G)
                              and then State.Prices (G) <= Maximum_Prices (G));

   function Can_Buy
     (State    : Game_State;
      Good     : Good_Kind;
      Quantity : Long_Integer) return Boolean
     with Pre => Invariant (State);

   function Can_Sell
     (State    : Game_State;
      Good     : Good_Kind;
      Quantity : Long_Integer) return Boolean
     with Pre => Invariant (State);

   procedure Buy
     (State    : in out Game_State;
      Good     : Good_Kind;
      Quantity : Long_Integer)
     with Pre  => Invariant (State)
                  and then Can_Buy (State, Good, Quantity),
          Post => Invariant (State)
                  and then State.Random.Seed = State.Random'Old.Seed
                  and then State.Money =
                    State.Money'Old - Quantity * State.Prices (Good)
                  and then Get_Good (State, Good) =
                    Get_Good (State'Old, Good) + Quantity;

   procedure Sell
     (State    : in out Game_State;
      Good     : Good_Kind;
      Quantity : Long_Integer)
     with Pre  => Invariant (State)
                  and then Can_Sell (State, Good, Quantity),
          Post => Invariant (State)
                  and then State.Random.Seed = State.Random'Old.Seed
                  and then State.Money =
                    Clamp_Add
                      (State.Money'Old, Quantity * State.Prices (Good))
                  and then Get_Good (State, Good) =
                    Get_Good (State'Old, Good) - Quantity;

   function Score_Breakdown (State : Game_State) return Score_Array
     with Pre => Invariant (State);

   function Total_Score (State : Game_State) return Long_Integer
     with Pre => Invariant (State);

   function Rating_For_Score (Score : Long_Integer) return Rating_Band
     with Pre => Score >= 0;

   function Rating_For_State (State : Game_State) return Rating_Band
     with Pre => Invariant (State);

   function Rating_Message (Band : Rating_Band) return String;
end Euforia.Logic;

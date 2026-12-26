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

   type Allocation_Phase is
     (Allocation_Idle,
      Allocation_Choosing,
      Allocation_Food,
      Allocation_Seed,
      Allocation_Ready);

   type Feeding_Status is
     (Feeding_Satisfied,
      Feeding_Warning,
      Feeding_Unrest_Survived,
      Feeding_Revolution);

   type Economy_Result is
     (Year_Finished,
      Revolution_Occurred);

   type Final_Result is record
      Ending       : Ending_Kind;
      Years_Played : Long_Integer;
      Breakdown    : Score_Array;
      Total        : Long_Integer;
      Band         : Rating_Band;
   end record;

   Max_Pending_Theft : constant Long_Integer := Max_Resource * Term_Years;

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
      Allocation_Stage       : Allocation_Phase := Allocation_Idle;
      Food_Allocated         : Long_Integer := 0;
      Seed_Allocated         : Long_Integer := 0;
      Last_Salary            : Long_Integer := 0;
      Last_Harvest_Category  : Long_Integer := 0;
      Last_Harvest_Yield     : Long_Integer := 0;
      Last_Harvest_Amount    : Long_Integer := 0;
      Last_Rats              : Long_Integer := 0;
      Last_Births            : Long_Integer := 0;
      Last_Flight            : Long_Integer := 0;
      Last_Guard_Desertion   : Boolean := False;
      Last_Deserted          : Long_Integer := 0;
      Last_Gold_Theft        : Long_Integer := 0;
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
      and then State.Pending_Vizier_Total <= Max_Pending_Theft
      and then State.Last_Year_Vizier_Theft >= 0
      and then State.Last_Year_Vizier_Theft <= Max_Resource
      and then RNG.Invariant (State.Random)
      and then (for all G in Good_Kind =>
                  State.Prices (G) >= 1 and then State.Prices (G) <= 1_240)
      and then State.Food_Allocated >= 0
      and then State.Food_Allocated <= Max_Resource
      and then State.Seed_Allocated >= 0
      and then State.Seed_Allocated <= Max_Resource
      and then State.Food_Allocated + State.Seed_Allocated <= Max_Resource
      and then State.Last_Salary >= 0
      and then State.Last_Salary <=
        Max_Resource * Guard_Salary_Per_Person + Guard_Chief_Salary
      and then State.Last_Harvest_Category >= 0
      and then State.Last_Harvest_Category <= 4
      and then State.Last_Harvest_Yield >= 0
      and then State.Last_Harvest_Yield <= 11
      and then State.Last_Harvest_Amount >= 0
      and then State.Last_Harvest_Amount <= 11 * Max_Resource
      and then State.Last_Rats >= 0
      and then State.Last_Rats <= Max_Resource
      and then State.Last_Births >= 0
      and then State.Last_Births <= Max_Resource
      and then State.Last_Flight >= 0
      and then State.Last_Flight <= Max_Resource
      and then State.Last_Deserted >= 0
      and then State.Last_Deserted <= Max_Resource
      and then State.Last_Gold_Theft >= 0
      and then State.Last_Gold_Theft <= Max_Resource);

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

   function Food_Requirement (State : Game_State) return Long_Integer
     with Pre => Invariant (State);

   function Seed_Requirement (State : Game_State) return Long_Integer
     with Pre => Invariant (State);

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

   procedure Begin_Allocation (State : in out Game_State)
     with Pre  => Invariant (State)
                  and then State.Allocation_Stage = Allocation_Idle,
          Post => Invariant (State)
                  and then State.Allocation_Stage = Allocation_Choosing
                  and then State.Food_Allocated = 0
                  and then State.Seed_Allocated = 0
                  and then State.Random.Seed = State.Random'Old.Seed;

   procedure Auto_Allocate_Grain
     (State   : in out Game_State;
      Success : out Boolean)
     with Pre  => Invariant (State)
                  and then State.Allocation_Stage = Allocation_Choosing
                  and then State.Food_Allocated = 0
                  and then State.Seed_Allocated = 0,
          Post => Invariant (State)
                  and then State.Random.Seed = State.Random'Old.Seed
                  and then
                    (if Success then
                        State.Allocation_Stage = Allocation_Ready
                        and then State.Food_Allocated =
                          Food_Requirement (State'Old)
                        and then State.Seed_Allocated =
                          Seed_Requirement (State'Old)
                        and then State.Grain =
                          State.Grain'Old
                          - Food_Requirement (State'Old)
                          - Seed_Requirement (State'Old)
                     else
                        State.Allocation_Stage = Allocation_Food
                        and then State.Food_Allocated = 0
                        and then State.Seed_Allocated = 0
                        and then State.Grain = State.Grain'Old);

   procedure Choose_Manual_Allocation (State : in out Game_State)
     with Pre  => Invariant (State)
                  and then State.Allocation_Stage = Allocation_Choosing
                  and then State.Food_Allocated = 0
                  and then State.Seed_Allocated = 0,
          Post => Invariant (State)
                  and then State.Allocation_Stage = Allocation_Food
                  and then State.Food_Allocated = 0
                  and then State.Seed_Allocated = 0
                  and then State.Grain = State.Grain'Old
                  and then State.Random.Seed = State.Random'Old.Seed;

   procedure Allocate_Food
     (State  : in out Game_State;
      Amount : Long_Integer)
     with Pre  => Invariant (State)
                  and then State.Allocation_Stage = Allocation_Food
                  and then State.Food_Allocated = 0
                  and then State.Seed_Allocated = 0
                  and then Amount >= 0
                  and then Amount <= State.Grain,
          Post => Invariant (State)
                  and then State.Allocation_Stage = Allocation_Seed
                  and then State.Food_Allocated = Amount
                  and then State.Seed_Allocated = 0
                  and then State.Grain = State.Grain'Old - Amount
                  and then State.Random.Seed = State.Random'Old.Seed;

   procedure Allocate_Seed
     (State  : in out Game_State;
      Amount : Long_Integer)
     with Pre  => Invariant (State)
                  and then State.Allocation_Stage = Allocation_Seed
                  and then State.Seed_Allocated = 0
                  and then Amount >= 0
                  and then Amount <= State.Grain,
          Post => Invariant (State)
                  and then State.Allocation_Stage = Allocation_Ready
                  and then State.Seed_Allocated = Amount
                  and then State.Food_Allocated = State.Food_Allocated'Old
                  and then State.Grain = State.Grain'Old - Amount
                  and then State.Random.Seed = State.Random'Old.Seed;

   procedure Resolve_Feeding
     (State  : in out Game_State;
      Status : out Feeding_Status)
     with Pre  => Invariant (State)
                  and then State.Ending = In_Progress,
          Post => Invariant (State)
                  and then State.Food_Allocated = State.Food_Allocated'Old
                  and then State.Seed_Allocated = State.Seed_Allocated'Old
                  and then State.Allocation_Stage = State.Allocation_Stage'Old
                  and then State.Money = State.Money'Old
                  and then State.Gold = State.Gold'Old
                  and then State.Land = State.Land'Old
                  and then State.Grain = State.Grain'Old
                  and then State.Peasants = State.Peasants'Old
                  and then State.Guards = State.Guards'Old
                  and then State.Year = State.Year'Old
                  and then
                    (if Status = Feeding_Revolution then
                        State.Ending = Revolution
                        and then State.Years_Played = State.Year
                     else
                        State.Ending = In_Progress);

   procedure Resolve_Vizier_Recovery
     (State     : in out Game_State;
      Caught    : out Boolean;
      Recovered : out Long_Integer)
     with Pre  => Invariant (State),
          Post => Invariant (State)
                  and then
                    (if not State.Pending_Vizier_Theft'Old then
                        not Caught
                        and then Recovered = 0
                        and then State.Pending_Vizier_Theft = False
                        and then State.Pending_Vizier_Total =
                          State.Pending_Vizier_Total'Old
                        and then State.Random.Seed = State.Random'Old.Seed
                     elsif Caught then
                        State.Pending_Vizier_Theft = False
                        and then State.Pending_Vizier_Total = 0
                        and then Recovered >= 0
                        and then Recovered <= State.Pending_Vizier_Total'Old
                        and then State.Money =
                          Clamp_Add (State.Money'Old, Recovered)
                     else
                        State.Pending_Vizier_Theft = True
                        and then State.Pending_Vizier_Total =
                          State.Pending_Vizier_Total'Old
                        and then Recovered = 0
                        and then State.Money = State.Money'Old);

   procedure Run_Economy
     (State  : in out Game_State;
      Result : out Economy_Result)
     with Pre  => Invariant (State)
                  and then State.Allocation_Stage = Allocation_Ready
                  and then State.Ending = In_Progress,
          Post => Invariant (State)
                  and then State.Allocation_Stage = Allocation_Idle
                  and then State.Year = State.Year'Old
                  and then
                    (if Result = Revolution_Occurred then
                        State.Ending = Revolution
                        and then State.Years_Played = State.Year
                     else
                        State.Ending = In_Progress
                        and then State.Last_Harvest_Category <= 4
                        and then (State.Last_Harvest_Yield = 3
                                  or else State.Last_Harvest_Yield = 5
                                  or else State.Last_Harvest_Yield = 7
                                  or else State.Last_Harvest_Yield = 9
                                  or else State.Last_Harvest_Yield = 11)
                        and then State.Last_Salary <=
                          Max_Resource * Guard_Salary_Per_Person
                          + Guard_Chief_Salary);

   procedure End_Game
     (State  : in out Game_State;
      Reason : Ending_Kind)
     with Pre  => Invariant (State)
                  and then State.Ending = In_Progress
                  and then Reason /= In_Progress,
          Post => Invariant (State)
                  and then State.Ending = Reason
                  and then State.Years_Played = State.Year
                  and then State.Random.Seed = State.Random'Old.Seed;

   procedure End_Year
     (State            : in out Game_State;
      Continue_Playing : Boolean)
     with Pre  => Invariant (State)
                  and then State.Ending = In_Progress,
          Post => Invariant (State)
                  and then State.Random.Seed = State.Random'Old.Seed
                  and then
                    (if State.Year'Old = Term_Years then
                        State.Ending = Term_Completed
                        and then State.Years_Played = Term_Years
                        and then State.Year = Term_Years
                     elsif not Continue_Playing then
                        State.Ending = Retired
                        and then State.Years_Played = State.Year'Old
                        and then State.Year = State.Year'Old
                     else
                        State.Ending = In_Progress
                        and then State.Years_Played = State.Year'Old
                        and then State.Year = State.Year'Old + 1);

   function Build_Final_Result (State : Game_State) return Final_Result
     with Pre => Invariant (State)
                 and then State.Ending /= In_Progress;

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

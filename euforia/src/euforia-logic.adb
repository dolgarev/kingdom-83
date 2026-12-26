package body Euforia.Logic with SPARK_Mode => On is
   procedure Set_Resource
     (State : in out Game_State;
      Kind  : Resource_Kind;
      Value : Long_Integer)
   is
   begin
      case Kind is
         when Money_Item    => State.Money := Value;
         when Gold_Item     => State.Gold := Value;
         when Land_Item     => State.Land := Value;
         when Grain_Item    => State.Grain := Value;
         when Peasants_Item => State.Peasants := Value;
         when Guards_Item   => State.Guards := Value;
      end case;
   end Set_Resource;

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

   procedure Check_Trade_Blockade
     (State   : in out Game_State;
      Blocked : out Boolean)
   is
   begin
      RNG.Chance (State.Random, 25, Blocked);
   end Check_Trade_Blockade;

   procedure Process_Caravan_Return
     (State  : in out Game_State;
      Payout : out Long_Integer)
   is
   begin
      if State.Caravan_Counter = 5 then
         Payout := 6 * State.Caravan_Investment;
         State.Money := Clamp_Add (State.Money, Payout);
         State.Caravan_Counter := 0;
         State.Caravan_Investment := 0;
      else
         Payout := 0;
      end if;
   end Process_Caravan_Return;

   procedure Offer_Caravan
     (State   : in out Game_State;
      Offered : out Boolean)
   is
   begin
      if State.Caravan_Counter = 0 then
         RNG.Chance (State.Random, 25, Offered);
      else
         Offered := False;
      end if;
   end Offer_Caravan;

   procedure Send_Caravan
     (State  : in out Game_State;
      Amount : Long_Integer)
   is
   begin
      State.Money := State.Money - Amount;
      State.Caravan_Investment := Amount;
      State.Caravan_Counter := 1;
   end Send_Caravan;

   procedure Bandit_Raid
     (State     : in out Game_State;
      Attacked  : out Boolean;
      Full_Loss : out Boolean;
      Amount    : out Long_Integer)
   is
      Roll : Long_Integer;
   begin
      Attacked := False;
      Full_Loss := False;
      Amount := 0;
      if State.Caravan_Counter > 1 then
         RNG.Chance (State.Random, 20, Attacked);
         if Attacked then
            RNG.Chance (State.Random, 5, Full_Loss);
            if Full_Loss then
               Amount := State.Caravan_Investment;
               State.Caravan_Investment := 0;
               State.Caravan_Counter := 0;
            else
               RNG.Draw (State.Random, 40, Roll);
               Amount := (State.Caravan_Investment * Roll) / 100;
               State.Caravan_Investment :=
                 State.Caravan_Investment - Amount;
            end if;
         end if;
      end if;
   end Bandit_Raid;

   procedure Advance_Caravan (State : in out Game_State) is
   begin
      if State.Caravan_Counter > 0 then
         State.Caravan_Counter := State.Caravan_Counter + 1;
      end if;
   end Advance_Caravan;

   function Donation_Level
     (Money_Before : Long_Integer;
      Donation     : Long_Integer) return Temple_Donation_Level
   is
   begin
      if Money_Before = 0
        or else 100 * Donation <= Money_Before
      then
         return Donation_Up_To_1;
      elsif 100 * Donation <= 10 * Money_Before then
         return Donation_Up_To_10;
      elsif 100 * Donation <= 20 * Money_Before then
         return Donation_Up_To_20;
      elsif 100 * Donation <= 30 * Money_Before then
         return Donation_Up_To_30;
      elsif 100 * Donation <= 50 * Money_Before then
         return Donation_Up_To_50;
      else
         return Donation_Above_50;
      end if;
   end Donation_Level;

   procedure Check_Temple_Request
     (State     : in out Game_State;
      Requested : out Boolean)
   is
   begin
      RNG.Chance (State.Random, 20, Requested);
   end Check_Temple_Request;

   procedure Donate_To_Temple
     (State  : in out Game_State;
      Amount : Long_Integer;
      Level  : out Temple_Donation_Level;
      Built  : out Long_Integer)
   is
      Old_Money : constant Long_Integer := State.Money;
      Total     : Long_Integer;
   begin
      Level := Donation_Level (Old_Money, Amount);
      State.Money := Old_Money - Amount;
      Total := State.Temple_Fund + Amount;
      Built := Total / Temple_Threshold;
      State.Temple_Fund := Total mod Temple_Threshold;
      if State.Temples_Built > Max_Resource - Built then
         State.Temples_Built := Max_Resource;
      else
         State.Temples_Built := State.Temples_Built + Built;
      end if;
   end Donate_To_Temple;

   procedure Check_Pending_Marriage_War
     (State    : in out Game_State;
      Attacked : out Boolean)
   is
   begin
      Attacked := State.Pending_Marriage_War;
      if State.Pending_Marriage_War then
         State.Pending_Marriage_War := False;
      end if;
   end Check_Pending_Marriage_War;

   procedure Check_Guard_War
     (State    : in out Game_State;
      Attacked : out Boolean;
      Offered  : out Boolean)
   is
      Roll : Long_Integer;
   begin
      Attacked := False;
      Offered := False;
      RNG.Draw (State.Random, 100, Roll);
      if State.Guards < 100 then
         Attacked := Roll > State.Guards;
      else
         Offered := Roll < 30;
      end if;
   end Check_Guard_War;

   procedure Begin_War
     (State : in out Game_State;
      War   : out War_Context)
   is
      Pool     : Long_Integer;
      Enemy    : Long_Integer;
      Estimate : Long_Integer;
      Low      : Long_Integer;
      High     : Long_Integer;
   begin
      Pool := 2 * (State.Guards + State.Peasants);
      if Pool = 0 then
         Enemy := 0;
      else
         RNG.Draw (State.Random, Pool, Enemy);
      end if;
      if Enemy = 0 then
         Estimate := 0;
      else
         Low := (3 * Enemy + 3) / 4;
         High := (5 * Enemy) / 4;
         RNG.Draw_Range (State.Random, Low, High, Estimate);
      end if;
      War :=
        (Active   => True,
         Enemy    => Enemy,
         Estimate => Estimate,
         Your_Men => State.Guards);
   end Begin_War;

   procedure Mobilize_Peasants
     (State     : in out Game_State;
      War       : in out War_Context;
      Yes       : Boolean;
      Mobilized : out Long_Integer)
   is
      Percentage : Long_Integer;
   begin
      Mobilized := 0;
      if Yes then
         RNG.Draw_Range (State.Random, 50, 99, Percentage);
         Mobilized := (State.Peasants * Percentage) / 100;
         War.Your_Men := War.Your_Men + Mobilized;
      end if;
   end Mobilize_Peasants;

   procedure Hire_Mercenaries
     (State : in out Game_State;
      War   : in out War_Context;
      Count : Long_Integer)
   is
   begin
      State.Money := State.Money - Count * 100;
      War.Your_Men := War.Your_Men + Count;
   end Hire_Mercenaries;

   procedure Resolve_Battle
     (State   : in out Game_State;
      War     : in out War_Context;
      Outcome : out War_Outcome)
   is
      Total     : Long_Integer;
      Roll      : Long_Integer;
      Percentage : Long_Integer;
      Old_Value : Long_Integer;
      Gain      : Long_Integer;
      Loss      : Long_Integer;
      New_Value : Long_Integer;
      Victory   : Boolean;
   begin
      Total := War.Enemy + 2 * War.Your_Men;
      if Total = 0 then
         Victory := True;
      else
         RNG.Draw (State.Random, Total, Roll);
         Victory := Roll <= 2 * War.Your_Men;
      end if;

      for K in Resource_Kind loop
         Outcome.Changes (K) := 0;
      end loop;

      if Victory then
         for K in Resource_Kind loop
            if K /= Guards_Item then
               RNG.Draw_Range (State.Random, 10, 99, Percentage);
               Old_Value := Get_Resource (State, K);
               Gain := (Old_Value * Percentage) / 100;
               New_Value := Clamp_Add (Old_Value, Gain);
               Set_Resource (State, K, New_Value);
               Outcome.Changes (K) := New_Value - Old_Value;
            end if;
         end loop;
      else
         for K in Resource_Kind loop
            RNG.Draw_Range (State.Random, 10, 99, Percentage);
            Old_Value := Get_Resource (State, K);
            Loss := (Old_Value * Percentage) / 100;
            Set_Resource (State, K, Old_Value - Loss);
            Outcome.Changes (K) := -Loss;
         end loop;
      end if;

      Outcome.Enemy := War.Enemy;
      Outcome.Estimate := War.Estimate;
      Outcome.Your_Men := War.Your_Men;
      Outcome.Victory := Victory;
      War.Active := False;
   end Resolve_Battle;

   procedure Resolve_Inheritance
     (State    : in out Game_State;
      Received : out Boolean;
      Gains    : out Resource_Array)
   is
      Percentage : Long_Integer;
      Old_Value  : Long_Integer;
      Gain       : Long_Integer;
      New_Value  : Long_Integer;
   begin
      for K in Resource_Kind loop
         Gains (K) := 0;
      end loop;
      RNG.Chance (State.Random, 10, Received);
      if Received then
         for K in Resource_Kind loop
            RNG.Draw_Range (State.Random, 10, 99, Percentage);
            Old_Value := Get_Resource (State, K);
            Gain := (Old_Value * Percentage) / 100;
            New_Value := Clamp_Add (Old_Value, Gain);
            Set_Resource (State, K, New_Value);
            Gains (K) := New_Value - Old_Value;
         end loop;
      end if;
   end Resolve_Inheritance;

   procedure Resolve_Son_Birth
     (State : in out Game_State;
      Born  : out Boolean;
      Cost  : out Long_Integer)
   is
      Percentage : Long_Integer;
   begin
      Born := False;
      Cost := 0;
      if State.Married then
         RNG.Chance (State.Random, 10, Born);
         if Born then
            RNG.Draw_Range (State.Random, 20, 59, Percentage);
            Cost := (State.Money * Percentage) / 100;
            State.Money := State.Money - Cost;
         end if;
      end if;
   end Resolve_Son_Birth;

   procedure Check_Marriage_Proposal
     (State    : in out Game_State;
      Proposed : out Boolean;
      Dowry    : out Resource_Array)
   is
      Percentage : Long_Integer;
   begin
      for K in Resource_Kind loop
         Dowry (K) := 0;
      end loop;
      Proposed := False;
      if not State.Married then
         RNG.Chance (State.Random, 15, Proposed);
         if Proposed then
            for K in Resource_Kind loop
               RNG.Draw_Range (State.Random, 10, 99, Percentage);
               Dowry (K) := (Get_Resource (State, K) * Percentage) / 100;
            end loop;
         end if;
      end if;
   end Check_Marriage_Proposal;

   procedure Accept_Marriage_Proposal
     (State : in out Game_State;
      Dowry : Resource_Array;
      Cost  : out Long_Integer)
   is
      Percentage : Long_Integer;
      Old_Money  : constant Long_Integer := State.Money;
   begin
      RNG.Draw_Range (State.Random, 20, 59, Percentage);
      Cost := (Old_Money * Percentage) / 100;
      State.Money := Old_Money - Cost;
      for K in Resource_Kind loop
         Set_Resource
           (State, K, Clamp_Add (Get_Resource (State, K), Dowry (K)));
      end loop;
      State.Married := True;
   end Accept_Marriage_Proposal;

   procedure Reject_Marriage_Proposal (State : in out Game_State) is
   begin
      State.Pending_Marriage_War := True;
   end Reject_Marriage_Proposal;

   procedure Check_Queen_Death
     (State : in out Game_State;
      Died  : out Boolean)
   is
   begin
      Died := False;
      if State.Married then
         RNG.Chance (State.Random, 10, Died);
      end if;
   end Check_Queen_Death;

   procedure Apply_Queen_Funeral
     (State : in out Game_State;
      Cost  : out Long_Integer)
   is
      Percentage : Long_Integer;
      Old_Money  : constant Long_Integer := State.Money;
   begin
      RNG.Draw_Range (State.Random, 20, 59, Percentage);
      Cost := (Old_Money * Percentage) / 100;
      State.Money := Old_Money - Cost;
      State.Married := False;
   end Apply_Queen_Funeral;

   procedure Check_Queen_Request
     (State     : in out Game_State;
      Context   : out Queen_Request_Context;
      Requested : out Boolean)
   is
      Roll : Long_Integer;
   begin
      Context :=
        (Active   => False,
         Kind     => Dress_Request,
         Cost_Set => False,
         Cost     => 0);
      Requested := False;
      if State.Married then
         RNG.Draw (State.Random, 100, Roll);
         if Roll < 15 then
            Requested := True;
            Context.Active := True;
            Context.Kind := Dress_Request;
         else
            RNG.Draw (State.Random, 100, Roll);
            if Roll < 15 then
               Requested := True;
               Context.Active := True;
               Context.Kind := Ball_Request;
            end if;
         end if;
      end if;
   end Check_Queen_Request;

   procedure Set_Queen_Request_Cost
     (State   : in out Game_State;
      Context : in out Queen_Request_Context;
      Cost    : out Long_Integer)
   is
      Percentage : Long_Integer;
   begin
      RNG.Draw_Range (State.Random, 1, 30, Percentage);
      Cost := (State.Money * Percentage) / 100;
      Context.Cost := Cost;
      Context.Cost_Set := True;
   end Set_Queen_Request_Cost;

   procedure Pay_Queen_Request
     (State   : in out Game_State;
      Context : in out Queen_Request_Context;
      Yes     : Boolean;
      Paid    : out Long_Integer)
   is
      Cost : constant Long_Integer := Context.Cost;
   begin
      if Yes then
         Paid := Cost;
         State.Money := State.Money - Cost;
      else
         Paid := 0;
      end if;
      Context.Active := False;
      Context.Cost_Set := False;
      Context.Cost := 0;
   end Pay_Queen_Request;

   procedure Check_King_Illness
     (State : in out Game_State;
      Ill   : out Boolean)
   is
      Roll : Long_Integer;
   begin
      RNG.Draw (State.Random, 100, Roll);
      Ill := Roll < State.Year * 2;
   end Check_King_Illness;

   procedure Get_Healer_Cost
     (State : in out Game_State;
      Cost  : out Long_Integer)
   is
      Percentage : Long_Integer;
   begin
      RNG.Draw_Range (State.Random, 1, 30, Percentage);
      Cost := (State.Money * Percentage) / 100;
   end Get_Healer_Cost;

   procedure Resolve_Healer_Decision
     (State        : in out Game_State;
      Treat        : Boolean;
      Healer_Cost  : Long_Integer;
      Needs_Shaman : out Boolean)
   is
      Roll : Long_Integer;
   begin
      if Treat then
         State.Money := State.Money - Healer_Cost;
         RNG.Draw (State.Random, 100, Roll);
         Needs_Shaman := Roll < 5;
      else
         RNG.Draw (State.Random, 100, Roll);
         Needs_Shaman := Roll < State.Year * 2;
      end if;
   end Resolve_Healer_Decision;

   procedure Get_Shaman_Costs
     (State      : in out Game_State;
      Money_Cost : out Long_Integer;
      Gold_Cost  : out Long_Integer)
   is
      Percentage : Long_Integer;
   begin
      RNG.Draw_Range (State.Random, 1, 40, Percentage);
      Money_Cost := (State.Money * Percentage) / 100;
      Gold_Cost := State.Gold / 2;
   end Get_Shaman_Costs;

   procedure Resolve_Shaman
     (State      : in out Game_State;
      Money_Cost : Long_Integer;
      Gold_Cost  : Long_Integer;
      Accept_Treatment     : Boolean;
      Died       : out Boolean)
   is
      Roll : Long_Integer;
   begin
      if Accept_Treatment then
         State.Money := State.Money - Money_Cost;
         State.Gold := State.Gold - Gold_Cost;
         RNG.Draw (State.Random, 100, Roll);
         Died := Roll >= 20;
      else
         RNG.Draw (State.Random, 100, Roll);
         Died := Roll >= 5;
      end if;
      if Died then
         State.Ending := King_Died;
         State.Years_Played := State.Year;
      end if;
   end Resolve_Shaman;

   procedure Spend_New_Year_Ball
     (State  : in out Game_State;
      Amount : Long_Integer)
   is
   begin
      State.Money := State.Money - Amount;
   end Spend_New_Year_Ball;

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

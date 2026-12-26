with Ada.Calendar;
with Ada.Characters.Handling;
with Ada.Command_Line;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Text_IO.Unbounded_IO;
with Ada.Strings.Unbounded;
with Euforia.Logic;
with Euforia.RNG;

procedure Euforia.Main is
   use Ada.Text_IO;
   use Euforia.Logic;

   package CL renames Ada.Command_Line;
   package RNG renames Euforia.RNG;
   package UIO renames Ada.Text_IO.Unbounded_IO;
   package US renames Ada.Strings.Unbounded;

   End_Of_Input : exception;

   Has_Fixed_Seed : Boolean := False;
   Fixed_Seed     : Long_Integer := RNG.Initial_Seed;
   Seed_Counter   : Long_Integer := 0;

   function Img (Value : Long_Integer) return String is
      Raw : constant String := Long_Integer'Image (Value);
   begin
      if Raw'Length > 0 and then Raw (Raw'First) = ' ' then
         return Raw (Raw'First + 1 .. Raw'Last);
      end if;
      return Raw;
   end Img;

   function Resource_Name (Kind : Resource_Kind) return String is
   begin
      case Kind is
         when Money_Item    => return "Money";
         when Gold_Item     => return "Gold";
         when Land_Item     => return "Land";
         when Grain_Item    => return "Grain";
         when Peasants_Item => return "Peasants";
         when Guards_Item   => return "Guards";
      end case;
   end Resource_Name;

   function Good_Name (Good : Good_Kind) return String is
   begin
      case Good is
         when Gold_Good     => return "gold";
         when Land_Good     => return "land";
         when Grain_Good    => return "grain";
         when Peasants_Good => return "peasants";
         when Guards_Good   => return "guards";
      end case;
   end Good_Name;

   function Score_Name (Part : Score_Component_Kind) return String is
   begin
      case Part is
         when Money_Score    => return "Money";
         when Gold_Score     => return "Gold";
         when Land_Score     => return "Land";
         when Grain_Score    => return "Grain";
         when Peasants_Score => return "Peasants";
         when Guards_Score   => return "Guards";
         when Temples_Score  => return "Temples";
         when Years_Score    => return "Years";
      end case;
   end Score_Name;

   procedure Parse_Bounded_Number
     (Text  : String;
      High  : Long_Integer;
      Value : out Long_Integer;
      Valid : out Boolean)
   is
      Trimmed : constant String :=
        Ada.Strings.Fixed.Trim (Text, Ada.Strings.Both);
      Start   : Positive := Trimmed'First;
      Acc     : Long_Integer := 0;
      Digit   : Long_Integer;
   begin
      Value := 0;
      Valid := False;
      if Trimmed'Length = 0 then
         return;
      end if;
      if Trimmed (Start) = '+' then
         if Start = Trimmed'Last then
            return;
         end if;
         Start := Start + 1;
      end if;
      for I in Start .. Trimmed'Last loop
         if Trimmed (I) not in '0' .. '9' then
            return;
         end if;
         Digit := Long_Integer (Character'Pos (Trimmed (I)) - Character'Pos ('0'));
         if Acc > (High - Digit) / 10 then
            return;
         end if;
         Acc := Acc * 10 + Digit;
      end loop;
      if Acc <= High then
         Value := Acc;
         Valid := True;
      end if;
   end Parse_Bounded_Number;

   function Read_Line return String is
      Line : US.Unbounded_String;
   begin
      if End_Of_File (Standard_Input) then
         raise End_Of_Input;
      end if;
      begin
         UIO.Get_Line (Standard_Input, Line);
         return US.To_String (Line);
      exception
         when Ada.Text_IO.End_Error =>
            raise End_Of_Input;
      end;
   end Read_Line;

   function Ask_Number
     (Prompt : String;
      Low    : Long_Integer;
      High   : Long_Integer) return Long_Integer
   is
      Value : Long_Integer;
      Valid : Boolean;
   begin
      loop
         Put (Prompt & " (" & Img (Low) & ".." & Img (High) & "): ");
         Parse_Bounded_Number (Read_Line, High, Value, Valid);
         if Valid and then Value >= Low then
            return Value;
         end if;
         Put_Line ("Invalid value. Please enter an integer in "
                   & Img (Low) & ".." & Img (High) & ".");
      end loop;
   end Ask_Number;

   function Ask_Yes_No (Prompt : String) return Boolean is
   begin
      loop
         Put (Prompt & " (y/n): ");
         declare
            Answer : constant String :=
              Ada.Characters.Handling.To_Lower
                (Ada.Strings.Fixed.Trim (Read_Line, Ada.Strings.Both));
         begin
            if Answer = "y" or else Answer = "yes" then
               return True;
            elsif Answer = "n" or else Answer = "no" then
               return False;
            end if;
         end;
         Put_Line ("Please answer yes or no.");
      end loop;
   end Ask_Yes_No;

   procedure Show_Resources (State : Game_State) is
   begin
      Put_Line ("  Money:    " & Img (State.Money) & " rubles");
      Put_Line ("  Gold:     " & Img (State.Gold) & " kg");
      Put_Line ("  Land:     " & Img (State.Land) & " ha");
      Put_Line ("  Grain:    " & Img (State.Grain) & " t");
      Put_Line ("  Peasants: " & Img (State.Peasants));
      Put_Line ("  Guards:   " & Img (State.Guards));
   end Show_Resources;

   procedure Display_Status (State : Game_State) is
   begin
      Put_Line ("Year " & Img (State.Year) & " status:");
      Show_Resources (State);
   end Display_Status;

   procedure Show_Changes (Changes : Resource_Array) is
      Any : Boolean := False;
   begin
      for Kind in Resource_Kind loop
         if Changes (Kind) > 0 then
            Any := True;
            Put_Line ("  Gained " & Resource_Name (Kind) & ": "
                      & Img (Changes (Kind)));
         elsif Changes (Kind) < 0 then
            Any := True;
            Put_Line ("  Lost " & Resource_Name (Kind) & ": "
                      & Img (-Changes (Kind)));
         end if;
      end loop;
      if not Any then
         Put_Line ("  No resource changes.");
      end if;
   end Show_Changes;

   procedure Show_Dowry (Dowry : Resource_Array) is
      Any : Boolean := False;
   begin
      Put_Line ("The dowry includes:");
      for Kind in Resource_Kind loop
         if Dowry (Kind) > 0 then
            Any := True;
            Put_Line ("  " & Resource_Name (Kind) & ": "
                      & Img (Dowry (Kind)));
         end if;
      end loop;
      if not Any then
         Put_Line ("  no material goods.");
      end if;
   end Show_Dowry;

   procedure Show_Vizier_Report (State : Game_State) is
   begin
      Put_Line ("Vizier report for the previous year:");
      Put_Line ("  Guard salary paid: " & Img (State.Last_Salary));
      Put_Line ("  Harvest: yield " & Img (State.Last_Harvest_Yield)
                & " t/ha, total " & Img (State.Last_Harvest_Amount) & " t");
      if State.Last_Rats > 0 then
         Put_Line ("  Rats ate: " & Img (State.Last_Rats) & " t of grain");
      end if;
      if State.Last_Births > 0 then
         Put_Line ("  Births: " & Img (State.Last_Births) & " peasants");
      end if;
      if State.Last_Flight > 0 then
         Put_Line ("  Peasants fled: " & Img (State.Last_Flight));
      end if;
      if State.Last_Guard_Desertion then
         Put_Line ("  Guards deserted: " & Img (State.Last_Deserted));
      end if;
      if State.Last_Gold_Theft > 0 then
         Put_Line ("  Gold stolen: " & Img (State.Last_Gold_Theft) & " kg");
      end if;
      if State.Last_Year_Vizier_Theft > 0 then
         Put_Line ("  Vizier stole: " & Img (State.Last_Year_Vizier_Theft)
                   & " rubles");
      end if;
   end Show_Vizier_Report;

   procedure Show_Help is
   begin
      New_Line;
      Put_Line ("Kingdom of Euphoria - Help");
      Put_Line ("Each year you rule for up to 50 years. Your people need 3 t of grain per person per year.");
      Put_Line ("You may buy and sell gold, land, grain, peasants, and guards at the exchange.");
      Put_Line ("You may send a caravan for six times its investment, but bandits may raid it.");
      Put_Line ("Donations build temples worth 200 points each. Guard pay is 10 per guard plus 10 for the chief.");
      Put_Line ("Marriage, royal requests, illness, inheritance, and war may affect your reign.");
      Put_Line ("Feed everyone well: under 70% may cause revolt, and under 40% guarantees it.");
      Put_Line ("Final score combines money, gold, land, grain, peasants, guards, temples, and years ruled.");
      New_Line;
   end Show_Help;

   procedure Parse_Arguments (Valid : out Boolean) is
      Count : constant Natural := CL.Argument_Count;
      Value : Long_Integer;
      Ok    : Boolean;
   begin
      Valid := True;
      if Count = 0 then
         return;
      elsif Count = 2 and then CL.Argument (1) = "--seed" then
         Parse_Bounded_Number
           (CL.Argument (2), RNG.Modulus - 1, Value, Ok);
         if Ok and then RNG.Is_Valid_Seed (Value) then
            Has_Fixed_Seed := True;
            Fixed_Seed := Value;
         else
            Valid := False;
            Put_Line (Standard_Error,
                      "Error: --seed requires an integer in 1.."
                      & Img (RNG.Modulus - 1) & ".");
         end if;
      else
         Valid := False;
         Put_Line (Standard_Error, "Usage: euforia-main [--seed N]");
      end if;
   end Parse_Arguments;

   function Choose_Seed return Long_Integer is
      Now : constant Ada.Calendar.Time := Ada.Calendar.Clock;
      Y   : Ada.Calendar.Year_Number;
      M   : Ada.Calendar.Month_Number;
      D   : Ada.Calendar.Day_Number;
      Sec : Ada.Calendar.Day_Duration;
      Raw : Long_Integer;
   begin
      if Has_Fixed_Seed then
         return Fixed_Seed;
      end if;
      Ada.Calendar.Split (Now, Y, M, D, Sec);
      Seed_Counter := Seed_Counter + 1;
      Raw := Long_Integer (Y) * 10_000_000
        + Long_Integer (M) * 100_000
        + Long_Integer (D) * 1_000
        + Long_Integer (Sec * 10.0)
        + Seed_Counter * 104_729;
      if Raw < 0 then
         Raw := -Raw;
      end if;
      return (Raw mod (RNG.Modulus - 1)) + 1;
   end Choose_Seed;

   procedure Run_Exchange (State : in out Game_State) is
      Choice  : Long_Integer;
      Action  : Long_Integer;
      Good    : Good_Kind;
      Qty     : Long_Integer;
      Max_Qty : Long_Integer;
      Max_Own : Long_Integer;
   begin
      Generate_Prices (State);
      Put_Line ("You enter the exchange.");
      loop
         Put_Line ("Exchange prices and holdings:");
         for G in Good_Kind loop
            Put_Line ("  " & Img (Long_Integer (Good_Kind'Pos (G) + 1))
                      & ". " & Good_Name (G) & ": price "
                      & Img (State.Prices (G)) & " rubles, owned "
                      & Img (Get_Good (State, G)));
         end loop;
         Put_Line ("  6. Leave the exchange");
         Choice := Ask_Number ("Select a commodity", 1, 6);
         exit when Choice = 6;
         Good := Good_Kind'Val (Natural (Choice - 1));
         loop
            Put_Line (Good_Name (Good) & " - price: "
                      & Img (State.Prices (Good)) & " rubles, owned: "
                      & Img (Get_Good (State, Good)));
            Action := Ask_Number ("Action: 1 buy, 2 sell, 3 back", 1, 3);
            exit when Action = 3;
            if Action = 1 then
               Max_Own := Max_Resource - Get_Good (State, Good);
               Max_Qty := State.Money / State.Prices (Good);
               if Max_Qty > Max_Own then
                  Max_Qty := Max_Own;
               end if;
               Qty := Ask_Number ("Quantity to buy", 0, Max_Qty);
               if Can_Buy (State, Good, Qty) then
                  Buy (State, Good, Qty);
                  Put_Line ("Bought " & Img (Qty) & " " & Good_Name (Good)
                            & " for " & Img (Qty * State.Prices (Good))
                            & " rubles.");
               else
                  Put_Line ("That purchase is not possible.");
               end if;
            else
               Qty := Ask_Number
                 ("Quantity to sell", 0, Get_Good (State, Good));
               if Can_Sell (State, Good, Qty) then
                  Sell (State, Good, Qty);
                  Put_Line ("Sold " & Img (Qty) & " " & Good_Name (Good)
                            & " for " & Img (Qty * State.Prices (Good))
                            & " rubles.");
               else
                  Put_Line ("That sale is not possible.");
               end if;
            end if;
         end loop;
      end loop;
   end Run_Exchange;

   procedure Run_War (State : in out Game_State) is
      War      : War_Context;
      Outcome  : War_Outcome;
      Yes      : Boolean;
      Mobilized : Long_Integer;
      Mercs    : Long_Integer;
   begin
      Begin_War (State, War);
      Put_Line ("War! Enemy strength is estimated at " & Img (War.Estimate)
                & " (your guards: " & Img (State.Guards) & ").");
      Yes := Ask_Yes_No ("Mobilize peasants?");
      Mobilize_Peasants (State, War, Yes, Mobilized);
      if Yes then
         Put_Line ("Mobilized peasants: " & Img (Mobilized));
      end if;
      Yes := Ask_Yes_No ("Hire mercenaries for 100 rubles each?");
      if Yes then
         Mercs := Ask_Number ("Number of mercenaries", 0, State.Money / 100);
         Hire_Mercenaries (State, War, Mercs);
         Put_Line ("Hired mercenaries: " & Img (Mercs));
      end if;
      Put_Line ("Enemy strength: " & Img (War.Enemy)
                & "; your strength: " & Img (War.Your_Men));
      Resolve_Battle (State, War, Outcome);
      if Outcome.Victory then
         Put_Line ("You won the war!");
      else
         Put_Line ("You lost the war.");
      end if;
      Show_Changes (Outcome.Changes);
   end Run_War;

   procedure Run_Allocation (State : in out Game_State) is
      Manual  : Boolean;
      Success : Boolean;
      Amount  : Long_Integer;
   begin
      Begin_Allocation (State);
      Manual := Ask_Yes_No ("Distribute grain manually?");
      if not Manual then
         Auto_Allocate_Grain (State, Success);
         if Success then
            Put_Line ("Automatic allocation: food " & Img (State.Food_Allocated)
                      & " t, seed " & Img (State.Seed_Allocated)
                      & " t, grain left " & Img (State.Grain) & " t.");
            return;
         else
            Put_Line ("Not enough grain for automatic allocation. Allocate manually.");
         end if;
      else
         Choose_Manual_Allocation (State);
      end if;
      Amount := Ask_Number ("Grain allocated for food", 0, State.Grain);
      Allocate_Food (State, Amount);
      Amount := Ask_Number
        ("Grain allocated for seed", 0, State.Grain);
      Allocate_Seed (State, Amount);
      Put_Line ("Manual allocation: food " & Img (State.Food_Allocated)
                & " t, seed " & Img (State.Seed_Allocated)
                & " t, grain left " & Img (State.Grain) & " t.");
   end Run_Allocation;

   procedure Show_Final_Report (State : Game_State) is
      Result : constant Final_Result := Build_Final_Result (State);
   begin
      New_Line;
      Put_Line ("=== Final report ===");
      case Result.Ending is
         when Revolution =>
            Put_Line ("Ending: revolution - the people have overthrown the king.");
         when King_Died =>
            Put_Line ("Ending: the king has died.");
         when Retired =>
            Put_Line ("Ending: retired after " & Img (Result.Years_Played)
                      & " years.");
         when Term_Completed =>
            Put_Line ("Ending: the 50-year term is complete.");
         when In_Progress =>
            Put_Line ("Ending: in progress.");
      end case;
      Put_Line ("Final resources:");
      Show_Resources (State);
      Put_Line ("Score breakdown:");
      for Part in Score_Component_Kind loop
         Put_Line ("  " & Score_Name (Part) & ": "
                   & Img (Result.Breakdown (Part)));
      end loop;
      Put_Line ("Total score: " & Img (Result.Total));
      Put_Line ("Rating " & Img (Long_Integer (Result.Band)) & ": "
                & Rating_Message (Result.Band));
      New_Line;
   end Show_Final_Report;

   procedure Play_New_Game is
      State     : Game_State;
      Seed      : constant Long_Integer := Choose_Seed;
      Continue  : Boolean;
      Finished  : Boolean := False;
      Blocked   : Boolean;
      Offered   : Boolean;
      Attacked  : Boolean;
      Full_Loss : Boolean;
      Amount    : Long_Integer;
      Requested : Boolean;
      Level     : Temple_Donation_Level;
      Built     : Long_Integer;
      Caught    : Boolean;
      Recovered : Long_Integer;
      Received  : Boolean;
      Gains     : Resource_Array;
      Born      : Boolean;
      Cost      : Long_Integer;
      Proposed  : Boolean;
      Dowry     : Resource_Array;
      Died      : Boolean;
      Queen_Ctx : Queen_Request_Context;
      Queen_Req : Boolean;
      Ill       : Boolean;
      Treat     : Boolean;
      Needs_Shaman : Boolean;
      Healer_Cost  : Long_Integer;
      Shaman_Money : Long_Integer;
      Shaman_Gold  : Long_Integer;
      Accept_Treat : Boolean;
      Feed_Status  : Feeding_Status;
      Eco_Result   : Economy_Result;
   begin
      Initialize (State, Seed);
      Put_Line ("New game. Seed: " & Img (Seed));
      while not Finished loop
         Display_Status (State);
         if State.Year > 1 then
            Show_Vizier_Report (State);
         end if;

         Process_Caravan_Return (State, Amount);
         if Amount > 0 then
            Put_Line ("Your caravan returned with " & Img (Amount)
                      & " rubles.");
         end if;

         Check_Trade_Blockade (State, Blocked);
         if Blocked then
            Put_Line ("An international crisis blocks trade this year.");
         else
            if Ask_Yes_No ("Do you wish to trade?") then
               Run_Exchange (State);
            end if;
         end if;

         if State.Caravan_Counter = 0 then
            Offer_Caravan (State, Offered);
            if Offered then
               if Ask_Yes_No ("Send a caravan for six times the investment?") then
                  Amount := Ask_Number ("Caravan investment", 0, State.Money);
                  Send_Caravan (State, Amount);
                  Put_Line ("Caravan dispatched with " & Img (Amount)
                            & " rubles.");
               end if;
            end if;
         end if;

         Bandit_Raid (State, Attacked, Full_Loss, Amount);
         if Attacked then
            if Full_Loss then
               Put_Line ("Bandits attacked and plundered the whole caravan ("
                         & Img (Amount) & " rubles lost).");
            else
               Put_Line ("Bandits attacked the caravan and stole "
                         & Img (Amount) & " rubles.");
            end if;
         end if;
         Advance_Caravan (State);

         Check_Temple_Request (State, Requested);
         if Requested then
            Put_Line ("The metropolitan asks for a donation to the temple.");
            Amount := Ask_Number ("Donation", 0, State.Money);
            Donate_To_Temple (State, Amount, Level, Built);
            case Level is
               when Donation_Up_To_1 =>
                  Put_Line ("The metropolitan thanks you for the modest donation.");
               when Donation_Up_To_10 =>
                  Put_Line ("The metropolitan is pleased.");
               when Donation_Up_To_20 =>
                  Put_Line ("The metropolitan is grateful.");
               when Donation_Up_To_30 =>
                  Put_Line ("The metropolitan blesses your generosity.");
               when Donation_Up_To_50 =>
                  Put_Line ("The metropolitan proclaims your great generosity.");
               when Donation_Above_50 =>
                  Put_Line ("The metropolitan is overwhelmed by your generosity.");
            end case;
            if Built > 0 then
               Put_Line ("Temples built: " & Img (Built)
                         & "; total temples: " & Img (State.Temples_Built));
            end if;
         end if;

         Check_Pending_Marriage_War (State, Attacked);
         if Attacked then
            Put_Line ("A neighboring ruler attacks to avenge a refused marriage.");
            Run_War (State);
         end if;

         Check_Guard_War (State, Attacked, Offered);
         if Attacked then
            Put_Line ("Enemy forces attack the kingdom.");
            Run_War (State);
         elsif Offered then
            if Ask_Yes_No ("Declare war on a neighbor?") then
               Run_War (State);
            end if;
         end if;

         if State.Pending_Vizier_Theft then
            Resolve_Vizier_Recovery (State, Caught, Recovered);
            if Caught then
               Put_Line ("The vizier was caught and " & Img (Recovered)
                         & " rubles were recovered.");
            end if;
         end if;

         Resolve_Inheritance (State, Received, Gains);
         if Received then
            Put_Line ("You received an inheritance:");
            Show_Changes (Gains);
         end if;

         Resolve_Son_Birth (State, Born, Cost);
         if Born then
            Put_Line ("A son was born! The banquet cost " & Img (Cost)
                      & " rubles.");
         end if;

         Check_Marriage_Proposal (State, Proposed, Dowry);
         if Proposed then
            Put_Line ("A neighboring ruler proposes marriage to his daughter.");
            Show_Dowry (Dowry);
            if Ask_Yes_No ("Accept the marriage?") then
               Accept_Marriage_Proposal (State, Dowry, Cost);
               Put_Line ("You accepted; the wedding cost " & Img (Cost)
                         & " rubles.");
            else
               Reject_Marriage_Proposal (State);
               Put_Line ("You refused; the neighbor is offended.");
            end if;
         end if;

         Check_Queen_Death (State, Died);
         if Died then
            declare
               Messenger : Boolean;
            begin
               Messenger := Ask_Yes_No ("Admit the messenger?");
               pragma Unreferenced (Messenger);
               Apply_Queen_Funeral (State, Cost);
               Put_Line ("The queen died; the funeral cost " & Img (Cost)
                         & " rubles.");
            end;
         end if;

         Check_Queen_Request (State, Queen_Ctx, Queen_Req);
         if Queen_Req then
            if Queen_Ctx.Kind = Dress_Request then
               Put_Line ("The queen asks for a new dress.");
            else
               Put_Line ("The queen asks for a ball.");
            end if;
            if Ask_Yes_No ("Admit the messenger?") then
               Set_Queen_Request_Cost (State, Queen_Ctx, Cost);
               Put_Line ("The request costs " & Img (Cost) & " rubles.");
               if Ask_Yes_No ("Pay for the request?") then
                  Pay_Queen_Request (State, Queen_Ctx, True, Amount);
                  Put_Line ("The queen thanks you; paid " & Img (Amount)
                            & " rubles.");
               else
                  Pay_Queen_Request (State, Queen_Ctx, False, Amount);
                  Put_Line ("You refused the request.");
               end if;
            end if;
         end if;

         Check_King_Illness (State, Ill);
         if Ill then
            Put_Line ("The king is ill.");
            Get_Healer_Cost (State, Healer_Cost);
            Put_Line ("The healer asks " & Img (Healer_Cost) & " rubles.");
            Treat := Ask_Yes_No ("Pay the healer?");
            Resolve_Healer_Decision
              (State, Treat, Healer_Cost, Needs_Shaman);
            if Needs_Shaman then
               Put_Line ("The king needs a shaman.");
               Get_Shaman_Costs (State, Shaman_Money, Shaman_Gold);
               Put_Line ("The shaman asks " & Img (Shaman_Money)
                         & " rubles and " & Img (Shaman_Gold) & " kg of gold.");
               Accept_Treat := Ask_Yes_No ("Accept the shaman's treatment?");
               Resolve_Shaman
                 (State, Shaman_Money, Shaman_Gold, Accept_Treat, Died);
               if Died then
                  Put_Line ("The king died.");
               else
                  Put_Line ("The king survived.");
               end if;
            else
               Put_Line ("The king recovered.");
            end if;
         end if;

         if State.Ending /= In_Progress then
            Finished := True;
            exit;
         end if;

         Run_Allocation (State);
         Resolve_Feeding (State, Feed_Status);
         case Feed_Status is
            when Feeding_Satisfied =>
               Put_Line ("The people are well fed.");
            when Feeding_Warning =>
               Put_Line ("The people are underfed: they warn you to feed them.");
            when Feeding_Unrest_Survived =>
               Put_Line ("The people are hungry and restless, but no revolt occurred.");
            when Feeding_Revolution =>
               Put_Line ("The people have revolted!");
         end case;
         if Feed_Status = Feeding_Revolution then
            Finished := True;
            exit;
         end if;
         Run_Economy (State, Eco_Result);
         if Eco_Result = Revolution_Occurred then
            Finished := True;
            exit;
         end if;

         if State.Year >= Term_Years then
            End_Year (State, False);
            Finished := True;
            exit;
         end if;
         Continue := Ask_Yes_No ("Continue to the next year?");
         if not Continue then
            End_Year (State, False);
            Finished := True;
            exit;
         end if;
         if Ask_Yes_No ("Hold a New Year ball?") then
            Amount := Ask_Number ("Ball expense", 0, State.Money);
            Spend_New_Year_Ball (State, Amount);
            if Amount = 0 then
               Put_Line ("A ball with no expense? The court is not amused.");
            elsif State.Married then
               Put_Line ("The queen thanks you for the ball.");
            else
               Put_Line ("The courtiers thank you for the ball.");
            end if;
         end if;
         End_Year (State, True);
      end loop;
      Show_Final_Report (State);
   end Play_New_Game;

   procedure Main_Menu is
      Choice : Long_Integer;
   begin
      loop
         New_Line;
         Put_Line ("Main menu:");
         Put_Line ("  1. New game");
         Put_Line ("  2. Help");
         Put_Line ("  3. Exit");
         Choice := Ask_Number ("Choice", 1, 3);
         case Choice is
            when 1 => Play_New_Game;
            when 2 => Show_Help;
            when others =>
               Put_Line ("Goodbye.");
               return;
         end case;
      end loop;
   end Main_Menu;

begin
   --  Parse arguments before entering the menu.
   declare
      Valid : Boolean;
   begin
      Parse_Arguments (Valid);
      if not Valid then
         CL.Set_Exit_Status (CL.Failure);
         return;
      end if;
   end;

   Put_Line ("KINGDOM OF EUPHORIA");
   Put_Line ("An independent Ada 2022 implementation of the 1998 game by Ponpa Dmitriy.");
   Put_Line ("Version 1.2 - Ada edition");
   New_Line;
   Main_Menu;
exception
   when End_Of_Input =>
      New_Line;
      Put_Line ("End of input. Goodbye.");
end Euforia.Main;

with Ada.Command_Line;
with Ada.Exceptions;
with Ada.Text_IO; use Ada.Text_IO;
with Kingdom.Logic; use Kingdom.Logic;

procedure Kingdom_Modern_Tests is
   Test_Failure : exception;
   Failed       : Natural := 0;
   type Test_Procedure is access procedure;

   procedure Check (Condition : Boolean; Message : String) is
   begin
      if not Condition then
         raise Test_Failure with Message;
      end if;
   end Check;

   procedure Run_Test (Name : String; Proc : Test_Procedure) is
   begin
      Proc.all;
      Put_Line ("OK   " & Name);
   exception
      when E : Test_Failure =>
         Failed := Failed + 1;
         Put_Line ("FAIL " & Name & ": " & Ada.Exceptions.Exception_Message (E));
      when E : others =>
         Failed := Failed + 1;
         Put_Line ("FAIL " & Name & ": " & Ada.Exceptions.Exception_Information (E));
   end Run_Test;

   procedure Test_Rng_And_Price is
      State : Game_State;
   begin
      Initialize (State);
      Check (State.Seed = 12_345, "initial seed must be 12345");
      Prepare_Land_Price (State);
      Check (State.Land_Price = 17, "first price must be 17");
      Check (State.Seed = 207_482_415, "seed after first price roll");
      Prepare_Land_Price (State);
      Check (State.Land_Price = 25, "second price must be 25");
      Check (State.Seed = 1_790_989_824, "seed after second price roll");
   end Test_Rng_And_Price;

   procedure Test_Buy_And_Sell_Land is
      State : Game_State;
   begin
      Initialize (State);
      Prepare_Land_Price (State);
      Check (Can_Afford_Land (State, 164), "164 acres affordable");
      Check (not Can_Afford_Land (State, 165), "165 acres unaffordable");
      Check (not Can_Afford_Land (State, 1_000_000_001), "above input limit");
      Check (Has_Enough_Land (State, 1000), "1000 acres owned");
      Check (not Has_Enough_Land (State, 1001), "only 1000 acres owned");

      Buy_Land (State, 100);
      Check (State.Land = 1100, "land after buying 100");
      Check (State.Grain = 1100, "grain after buying 100 at 17");

      Sell_Land (State, 100);
      Check (State.Land = 1000, "land after selling 100");
      Check (State.Grain = 2800, "grain after selling 100 at 17");
   end Test_Buy_And_Sell_Land;

   procedure Test_Feed_People is
      State : Game_State;
   begin
      Initialize (State);
      Feed_People (State, 1500);
      Check (State.Starved = 25, "1500 bushels feed 75 of 100");
      Check (State.Grain = 1300, "grain after feeding 1500");
      Check (State.Population_Ref = 100, "reference population saved");
      Check (State.Population = 100, "population unchanged by feeding");

      Initialize (State);
      Feed_People (State, 2000);
      Check (State.Starved = 0, "2000 bushels feed all 100");
      Check (State.Grain = 800, "grain after feeding 2000");

      Initialize (State);
      Feed_People (State, 2500);
      Check (State.Starved = 0, "overfeeding causes no starvation");
      Check (State.Grain = 300, "overfed grain is still consumed");

      Initialize (State);
      Feed_People (State, 0);
      Check (State.Starved = 100, "feeding nothing starves everyone");
   end Test_Feed_People;

   procedure Test_Plant_Seeds_Limits is
      State : Game_State;
   begin
      Initialize (State);
      Check (Has_Enough_People (State, 1000), "100 people can tend 1000 acres");
      Check (not Has_Enough_People (State, 1001), "100 people cannot tend 1001 acres");
      Check (Has_Enough_Grain (State, 2800), "grain limit is inclusive");
      Check (not Has_Enough_Grain (State, 2801), "grain limit rejects 2801");

      State.Population := 101;
      Check (Has_Enough_People (State, 1010), "101 people can tend 1010 acres");
      Check (not Has_Enough_People (State, 1011), "101 people cannot tend 1011 acres");

      Initialize (State);
      Plant_Seeds (State, 100);
      Check (State.Yield = 1, "first harvest roll must be 1");
      Check (State.Rats_Ate = 0, "odd rat roll eats nothing");
      Check (State.Grain = 2850, "grain after planting 100 acres");
      Check (State.Land = 1000, "land unchanged by planting");
      Check (State.Population = 100, "population unchanged by planting");
      Check (State.Seed = 1_790_989_824, "seed after yield and rat rolls");
   end Test_Plant_Seeds_Limits;

   procedure Test_Impeachment_Boundary is
      State : Game_State;
   begin
      Initialize (State);
      State.Starved := 45;
      Process_Events (State);
      Check (State.Outcome = Playing, "45 of 100 must not impeach");
      Check (State.Year = 2, "45 of 100 advances to year 2");
      Check (State.Years_Played = 1, "one year played");
      Check (State.Starvation_Sum = 45, "45 percent starvation recorded");
      Check (State.Total_Starved = 45, "total starved recorded");
      Check (State.Immigrants = 3, "immigration roll 1 brings 3");
      Check (State.Population = 58, "55 survivors plus 3 immigrants");
      Check (State.Plague_Struck = False, "no plague on roll 84");
      Check (State.Seed = 1_790_989_824, "seed after immigration and plague rolls");

      Initialize (State);
      State.Starved := 46;
      Process_Events (State);
      Check (State.Outcome = Impeached, "46 of 100 must impeach");
      Check (State.Year = 1, "impeachment keeps current year");
      Check (State.Years_Played = 1, "one year played at impeachment");
      Check (State.Starvation_Sum = 46, "46 percent starvation recorded");
      Check (State.Total_Starved = 46, "total starved at impeachment");
      Check (State.Immigrants = 0, "no immigration at impeachment");
      Check (State.Population = 54, "survivors after impeachment");
      Check (State.Plague_Struck = False, "no plague at impeachment");
      Check (State.Seed = 12_345, "impeachment consumes no random numbers");
      Check (Is_Finished (State), "impeached game is finished");
   end Test_Impeachment_Boundary;

   procedure Test_Plague_Event is
      State : Game_State;
   begin
      Initialize (State);
      State.Seed := 1;
      Process_Events (State);
      Check (State.Immigrants = 3, "immigration roll 1 brings 3");
      Check (State.Plague_Struck = True, "plague roll 14 must strike");
      Check (State.Population = 51, "plague leaves half of 103");
      Check (State.Plague_Deaths = 52, "plague deaths counted before halving");
      Check (State.Year = 2, "year advances after plague");
      Check (State.Years_Played = 1, "one year played");
      Check (State.Seed = 282_475_249, "seed after two event rolls");
   end Test_Plague_Event;

   procedure Test_Final_Metrics is
      State : Game_State;
   begin
      Initialize (State);
      State.Years_Played := 4;
      State.Starvation_Sum := 90;
      State.Land := 250;
      State.Population := 30;
      Check (Average_Starvation (State) = 22, "90 / 4 = 22");
      Check (Land_Per_Person (State) = 8, "250 / 30 = 8");

      Initialize (State);
      State.Years_Played := 0;
      State.Population := 0;
      Check (Average_Starvation (State) = 0, "no years gives average 0");
      Check (Land_Per_Person (State) = 0, "no population gives land 0");
   end Test_Final_Metrics;

   procedure Test_Year_Ten_Completion is
      State : Game_State;
   begin
      Initialize (State);
      State.Year := 10;
      Process_Events (State);
      Check (State.Outcome = Completed, "year 10 completes the term");
      Check (State.Year = 10, "completed game keeps year 10");
      Check (State.Years_Played = 1, "year 10 counted as played");
      Check (State.Immigrants = 3, "immigration still applied in year 10");
      Check (State.Population = 103, "population after immigration");
      Check (State.Plague_Struck = False, "no plague on roll 84");
      Check (Is_Finished (State), "completed game is finished");
   end Test_Year_Ten_Completion;

begin
   Run_Test ("modern_rng_and_price", Test_Rng_And_Price'Access);
   Run_Test ("modern_buy_and_sell_land", Test_Buy_And_Sell_Land'Access);
   Run_Test ("modern_feed_people", Test_Feed_People'Access);
   Run_Test ("modern_plant_seeds_limits", Test_Plant_Seeds_Limits'Access);
   Run_Test ("modern_impeachment_boundary", Test_Impeachment_Boundary'Access);
   Run_Test ("modern_plague_event", Test_Plague_Event'Access);
   Run_Test ("modern_final_metrics", Test_Final_Metrics'Access);
   Run_Test ("modern_year_ten_completion", Test_Year_Ten_Completion'Access);

   if Failed = 0 then
      Put_Line ("All 8 kingdom_modern unit tests passed.");
   else
      Put_Line ("FAILED: kingdom_modern unit tests.");
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
   end if;
end Kingdom_Modern_Tests;

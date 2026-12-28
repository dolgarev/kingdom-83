with Ada.Text_IO;
with Euforia_1984.Logic;

procedure Euforia_1984.Main is
   State : Euforia_1984.Logic.Game_State;
begin
   Euforia_1984.Logic.Initialize (State, 12_345);
   Ada.Text_IO.Put_Line ("Kingdom of Euphoria - 1984 BASIC variant");
end Euforia_1984.Main;

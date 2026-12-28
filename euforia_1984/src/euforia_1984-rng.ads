package Euforia_1984.RNG with SPARK_Mode => On is
   Modulus : constant Long_Integer := 2_147_483_647;
   Multiplier : constant Long_Integer := 16_807;
   Initial_Seed : constant Long_Integer := 12_345;
   Unit_Modulus : constant Long_Integer := 1_000_000;

   function Is_Valid_Seed (Seed : Long_Integer) return Boolean is
     (Seed >= 1 and then Seed < Modulus);

   type Generator is record
      Seed : Long_Integer := Initial_Seed;
   end record;

   function Invariant (Gen : Generator) return Boolean is
     (Is_Valid_Seed (Gen.Seed));

   procedure Reset (Gen : out Generator; Seed : Long_Integer)
     with Pre  => Is_Valid_Seed (Seed),
          Post => Invariant (Gen) and then Gen.Seed = Seed;

   --  Uniform integer in 0 .. Limit - 1. Draw (0) returns 0 without
   --  advancing the generator. Rejection sampling removes modulo bias.
   procedure Draw
     (Gen   : in out Generator;
      Limit : Long_Integer;
      Value : out Long_Integer)
     with Pre  => Invariant (Gen)
                  and then Limit >= 0
                  and then Limit < Modulus,
          Post => Invariant (Gen)
                  and then Value >= 0
                  and then (if Limit = 0 then Value = 0
                            else Value < Limit);

   procedure Unit_Roll
     (Gen  : in out Generator;
      Roll : out Long_Integer)
     with Pre  => Invariant (Gen),
          Post => Invariant (Gen)
                  and then Roll >= 0
                  and then Roll < Unit_Modulus;
end Euforia_1984.RNG;

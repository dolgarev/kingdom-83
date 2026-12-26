package Euforia.RNG with SPARK_Mode => On is
   Modulus : constant Long_Integer := 2_147_483_647;
   Multiplier : constant Long_Integer := 16_807;
   Initial_Seed : constant Long_Integer := 12_345;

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

   procedure Draw_Range
     (Gen   : in out Generator;
      Low   : Long_Integer;
      High  : Long_Integer;
      Value : out Long_Integer)
     with Pre  => Invariant (Gen)
                  and then Low >= 0
                  and then High >= Low
                  and then High - Low + 1 < Modulus,
          Post => Invariant (Gen)
                  and then Value >= Low
                  and then Value <= High;

   --  Result is True with probability Percent / 100.
   procedure Chance
     (Gen     : in out Generator;
      Percent : Long_Integer;
      Result  : out Boolean)
     with Pre  => Invariant (Gen)
                  and then Percent >= 0
                  and then Percent <= 100,
          Post => Invariant (Gen);
end Euforia.RNG;

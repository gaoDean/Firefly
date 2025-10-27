// Simplified pass for ARM compatibility
// This pass avoids geometry shaders for better performance on ARM-based Macs.

float _FxState;
float _AngleOfAttack;
int _Hdr;
int _UnityEditor = 0;
int _VertexSamples = 3;

float _LengthMultiplier;

float _TrailAlphaMultiplier;
float _BlueMultiplier;
float _SideMultiplier;
float _OpacityMultiplier;
float _WrapOpacityMultiplier;
float _WrapFresnelModifier;
float _StreakProbability;
float _StreakThreshold;

float4 _SecondaryColor;
float4 _PrimaryColor;
float4 _TertiaryColor;
float4 _StreakColor;
float4 _LayerColor;
float4 _LayerStreakColor;

float2 _RandomnessFactor;

struct VS_INPUT
{
	float4 position : POSITION;
	float3 normal : NORMAL;
	float2 uv : TEXCOORD0;
};

struct PS_INPUT
{
	float4 position : SV_POSITION;
	half4 color : COLOR;
	float3 positionWS : TEXCOORD1;
	float3 positionOS : TEXCOORD2;
	float4 screenPos : TEXCOORD4;
	float2 trailPos : TEXCOORD6;
	float layer : TEXCOORD7;
	float4 airstreamNDC : TEXCOORD8;
};

PS_INPUT vert(VS_INPUT IN)
{
	PS_INPUT OUT;

	// Basic vertex transformation
	OUT.position = UnityObjectToClipPos(IN.position);
	OUT.positionWS = mul(unity_ObjectToWorld, IN.position);
	OUT.positionOS = IN.position.xyz;
	OUT.screenPos = OUT.position;

	// Calculate airstream position
	float4 airstreamPosition = mul(_AirstreamVP, float4(OUT.positionWS, 1));
	OUT.airstreamNDC = float4(airstreamPosition.xyz / airstreamPosition.w, airstreamPosition.w);

	// Determine trail length and direction
	float entrySpeed = _EntryStrength / 4000 - 0.08 * _FxState;
	float baseLength = _EntryStrength * 0.0013;
	float3 trailDir = -normalize(UnityWorldToObjectDir(_Velocity));
	float3 displacement = trailDir * baseLength * _LengthMultiplier;

	// Apply displacement to vertex position
	OUT.position = UnityObjectToClipPos(IN.position.xyz + displacement);

	// Pass other data to the fragment shader
	OUT.trailPos = float2(0, 1); // Simplified trail position
	OUT.layer = 0;

	// Determine color based on entry strength
	float4 col = lerp(_PrimaryColor, _SecondaryColor, saturate(entrySpeed));
	OUT.color = col;
	OUT.color.a = saturate(entrySpeed / 0.025) * 0.004 * _TrailAlphaMultiplier;

	return OUT;
}

half4 frag(PS_INPUT IN) : SV_Target
{
	// Basic fragment shader logic, adapted from the original gs_frag
	float4 c = IN.color;

	// Simple alpha calculation
	c.a *= _OpacityMultiplier;

	// Dithering
	float DitheringGrain = 0.5 / 255.0;
	float dither = _DitherTex.SampleLevel(sampler_DitherTex, IN.screenPos.xy / _ScreenParams.xy * 500 + _Time.x, 0).r;
	float3 cd = lerp(c.rgb, dither, DitheringGrain);
	c.rgb = lerp(cd + (-DitheringGrain / 4), c.rgb, _Hdr);

	return c;
}
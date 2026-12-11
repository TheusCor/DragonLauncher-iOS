#import <Foundation/Foundation.h>
// Read-only catalog from the selected instance, no writes to options.txt.
NSArray<NSDictionary *> *DragonReadModBindings(void);
NSString *DragonBindingDisplayName(NSString *name);

// Exact action identity; ambiguous or missing bindings are not guessed.
NSNumber *DragonResolveModBinding(NSArray<NSDictionary *> *catalog,NSString *action);
